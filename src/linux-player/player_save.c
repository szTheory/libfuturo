/* SPDX-License-Identifier: Apache-2.0 */
#if defined(__APPLE__)
#define _DARWIN_C_SOURCE
#else
#define _GNU_SOURCE
#endif
#define _POSIX_C_SOURCE 200809L

#include "player_save.h"

#include "sha256.h"

#include <errno.h>
#include <fcntl.h>
#include <limits.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <sys/types.h>
#include <unistd.h>

enum {
    save_header_bytes = 120,
    max_profile_bytes = 256,
    max_configuration_bytes = 256,
    max_media_identity_bytes = 128,
    max_media_bytes = 32 * 1024,
    max_record_bytes = save_header_bytes + max_profile_bytes +
                       max_configuration_bytes + max_media_identity_bytes +
                       max_media_bytes,
    save_version = 1,
};

static const uint8_t save_magic[8] = {'L', 'F', 'P', 'S', 'A', 'V', '1', 0};

static const char *const error_invalid_session =
    "The loaded game could not be identified for battery saves.";
static const char *const error_copy_media =
    "The loaded game's battery data could not be read.";
static const char *const error_save_directory =
    "The private local save directory is unavailable.";
static const char *const error_invalid_record =
    "The existing local battery save is malformed or belongs to different content.";
static const char *const error_import =
    "The existing local battery save could not be restored by the core.";
static const char *const error_save_conflict =
    "The local battery save changed in another player; reopen the game before saving.";
static const char *const error_write =
    "The local battery save could not be written safely.";
static const char *const error_too_large =
    "The loaded game's battery data exceeds the local save limit.";

typedef struct save_identity {
    const char *profile;
    size_t profile_length;
    const char *configuration;
    size_t configuration_length;
    const char *media_identity;
    size_t media_identity_length;
    size_t content_length;
    size_t media_extent;
    uint8_t content_digest[32];
    uint8_t identity_digest[32];
} save_identity;

static void set_error(const char **error, const char *message)
{
    if (error)
        *error = message;
}

static void put_u32_be(uint8_t *destination, uint32_t value)
{
    destination[0] = (uint8_t)(value >> 24U);
    destination[1] = (uint8_t)(value >> 16U);
    destination[2] = (uint8_t)(value >> 8U);
    destination[3] = (uint8_t)value;
}

static void put_u64_be(uint8_t *destination, uint64_t value)
{
    for (size_t index = 0; index < 8U; ++index)
        destination[index] = (uint8_t)(value >> ((7U - index) * 8U));
}

static uint32_t get_u32_be(const uint8_t *source)
{
    return ((uint32_t)source[0] << 24U) |
           ((uint32_t)source[1] << 16U) |
           ((uint32_t)source[2] << 8U) | (uint32_t)source[3];
}

static uint64_t get_u64_be(const uint8_t *source)
{
    uint64_t value = 0U;
    for (size_t index = 0; index < 8U; ++index)
        value = (value << 8U) | source[index];
    return value;
}

static bool digest_bytes(const uint8_t *bytes, size_t length,
                         uint8_t digest[32])
{
    return bytes != NULL && digest != NULL &&
           lf_sha256_bytes(bytes, length, digest) != 0;
}

static bool build_identity(const PlayerSession *session,
                           const lf_media_info *media,
                           save_identity *identity)
{
    uint8_t canonical[8U + max_profile_bytes + 8U +
                      max_configuration_bytes + 8U +
                      max_media_identity_bytes + 8U + 32U + 8U];
    size_t offset = 0U;

    if (!session || !media || !identity || !session->dmg ||
        !session->instance || !session->content || session->content_size == 0U ||
        !session->profile.profile_id ||
        !session->profile.effective_configuration_id || !media->identity ||
        media->extent_bytes == 0U || media->extent_bytes > max_media_bytes)
        return false;

    const size_t profile_length =
        strnlen(session->profile.profile_id, max_profile_bytes + 1U);
    const size_t configuration_length = strnlen(
        session->profile.effective_configuration_id,
        max_configuration_bytes + 1U);
    const size_t media_identity_length =
        strnlen(media->identity, max_media_identity_bytes + 1U);
    if (profile_length == 0U || profile_length > max_profile_bytes ||
        configuration_length == 0U ||
        configuration_length > max_configuration_bytes ||
        media_identity_length == 0U ||
        media_identity_length > max_media_identity_bytes)
        return false;

    memset(identity, 0, sizeof(*identity));
    identity->profile = session->profile.profile_id;
    identity->profile_length = profile_length;
    identity->configuration = session->profile.effective_configuration_id;
    identity->configuration_length = configuration_length;
    identity->media_identity = media->identity;
    identity->media_identity_length = media_identity_length;
    identity->content_length = session->content_size;
    identity->media_extent = media->extent_bytes;
    if (!digest_bytes(session->content, session->content_size,
                      identity->content_digest))
        return false;

#define APPEND_IDENTITY_FIELD(length, value, count)                     \
    do {                                                                 \
        put_u64_be(canonical + offset, (uint64_t)(length));              \
        offset += 8U;                                                    \
        memcpy(canonical + offset, (value), (count));                    \
        offset += (count);                                               \
    } while (0)
    APPEND_IDENTITY_FIELD(profile_length, identity->profile,
                          profile_length);
    APPEND_IDENTITY_FIELD(configuration_length, identity->configuration,
                          configuration_length);
    APPEND_IDENTITY_FIELD(media_identity_length, identity->media_identity,
                          media_identity_length);
    put_u64_be(canonical + offset, (uint64_t)identity->content_length);
    offset += 8U;
    memcpy(canonical + offset, identity->content_digest,
           sizeof(identity->content_digest));
    offset += sizeof(identity->content_digest);
    put_u64_be(canonical + offset, (uint64_t)identity->media_extent);
    offset += 8U;
#undef APPEND_IDENTITY_FIELD

    return digest_bytes(canonical, offset, identity->identity_digest);
}

/* The configured data-home path belongs to the user and may itself contain
 * symlinks (for example, a linked home directory). App-owned directories are
 * opened separately with O_NOFOLLOW below. */
static int open_absolute_directory(const char *path, bool create,
                                   bool *missing)
{
    int current = -1;
    const char *cursor = path;
    if (missing)
        *missing = false;
    if (!path || path[0] != '/') {
        errno = EINVAL;
        return -1;
    }
    current = open("/", O_RDONLY | O_DIRECTORY | O_CLOEXEC);
    if (current < 0)
        return -1;
    while (*cursor == '/')
        ++cursor;
    while (*cursor != '\0') {
        const char *start = cursor;
        size_t length = 0U;
        char *component = NULL;
        int next = -1;
        while (*cursor != '\0' && *cursor != '/') {
            ++cursor;
            ++length;
        }
        while (*cursor == '/')
            ++cursor;
        if (length == 0U)
            continue;
        if (length > 255U) {
            (void)close(current);
            errno = EINVAL;
            return -1;
        }
        component = (char *)malloc(length + 1U);
        if (!component) {
            (void)close(current);
            errno = ENOMEM;
            return -1;
        }
        memcpy(component, start, length);
        component[length] = '\0';
        next = openat(current, component,
                      O_RDONLY | O_DIRECTORY | O_CLOEXEC);
        if (next < 0 && errno == ENOENT && create) {
            if (mkdirat(current, component, 0700) != 0 && errno != EEXIST) {
                const int saved_errno = errno;
                free(component);
                (void)close(current);
                errno = saved_errno;
                return -1;
            }
            next = openat(current, component,
                          O_RDONLY | O_DIRECTORY | O_CLOEXEC);
        }
        const int saved_errno = errno;
        free(component);
        (void)close(current);
        if (next < 0) {
            if (saved_errno == ENOENT && missing)
                *missing = true;
            errno = saved_errno;
            return -1;
        }
        current = next;
    }
    return current;
}

static int open_child_directory(int parent, const char *name, bool create,
                                bool *missing)
{
    int child = openat(parent, name,
        O_RDONLY | O_DIRECTORY | O_CLOEXEC | O_NOFOLLOW);
    if (child < 0 && errno == ENOENT && create) {
        if (mkdirat(parent, name, 0700) != 0 && errno != EEXIST)
            return -1;
        child = openat(parent, name,
            O_RDONLY | O_DIRECTORY | O_CLOEXEC | O_NOFOLLOW);
    }
    if (child < 0 && errno == ENOENT && missing)
        *missing = true;
    return child;
}

static bool private_directory(int descriptor)
{
    struct stat status;
    return fstat(descriptor, &status) == 0 && S_ISDIR(status.st_mode) &&
           status.st_uid == geteuid() && (status.st_mode & 077U) == 0U;
}

static int open_store_directory(bool create, bool *missing)
{
    const char *xdg = getenv("XDG_DATA_HOME");
    const char *home = getenv("HOME");
    char *home_data = NULL;
    const char *base_path = NULL;
    int base = -1;
    int app = -1;
    int saves = -1;
    bool path_missing = false;

    if (xdg && xdg[0] == '/') {
        base_path = xdg;
    } else if (home && home[0] == '/') {
        const size_t home_length = strlen(home);
        static const char suffix[] = "/.local/share";
        if (home_length > SIZE_MAX - sizeof(suffix)) {
            errno = ENAMETOOLONG;
            return -1;
        }
        home_data = (char *)malloc(home_length + sizeof(suffix));
        if (!home_data)
            return -1;
        memcpy(home_data, home, home_length);
        memcpy(home_data + home_length, suffix, sizeof(suffix));
        base_path = home_data;
    } else {
        errno = ENOENT;
    }

    if (base_path)
        base = open_absolute_directory(base_path, create, &path_missing);
    free(home_data);

    if (base < 0) {
        if (missing)
            *missing = path_missing;
        return -1;
    }

    app = open_child_directory(base, "libfuturo-player", create,
                               &path_missing);
    (void)close(base);
    if (app < 0) {
        if (missing)
            *missing = path_missing;
        return -1;
    }
    if (!private_directory(app)) {
        (void)close(app);
        errno = EACCES;
        return -1;
    }
    saves = open_child_directory(app, "saves", create, &path_missing);
    (void)close(app);
    if (saves < 0) {
        if (missing)
            *missing = path_missing;
        return -1;
    }
    if (!private_directory(saves)) {
        (void)close(saves);
        errno = EACCES;
        return -1;
    }
    if (missing)
        *missing = false;
    return saves;
}

static void hex_digest(const uint8_t digest[32], char output[65])
{
    static const char digits[] = "0123456789abcdef";
    for (size_t index = 0; index < 32U; ++index) {
        output[index * 2U] = digits[digest[index] >> 4U];
        output[index * 2U + 1U] = digits[digest[index] & 0x0fU];
    }
    output[64] = '\0';
}

static bool make_names(const save_identity *identity, char save_name[80],
                       char *lock_name)
{
    char key[65];
    hex_digest(identity->identity_digest, key);
    const int save_length = snprintf(save_name, 80U, "%s.lfsave", key);
    int lock_length = 0;
    if (lock_name)
        lock_length = snprintf(lock_name, 80U, "%s.lock", key);
    return save_length > 0 && save_length < 80 &&
           (!lock_name || (lock_length > 0 && lock_length < 80));
}

static int open_lock_file(int directory, const char *name, bool write_lock)
{
    struct stat status;
    struct flock lock = {
        .l_type = write_lock ? F_WRLCK : F_RDLCK,
        .l_whence = SEEK_SET,
        .l_start = 0,
        .l_len = 0,
    };
    int descriptor = openat(directory, name,
        O_RDWR | O_CREAT | O_CLOEXEC | O_NOFOLLOW | O_NONBLOCK, 0600);
    if (descriptor < 0)
        return -1;
    if (fstat(descriptor, &status) != 0 || !S_ISREG(status.st_mode) ||
        status.st_uid != geteuid() || fchmod(descriptor, 0600) != 0) {
        const int saved_errno = errno != 0 ? errno : EACCES;
        (void)close(descriptor);
        errno = saved_errno;
        return -1;
    }
    while (fcntl(descriptor, F_SETLK, &lock) != 0) {
        if (errno == EINTR)
            continue;
        const int saved_errno = errno;
        (void)close(descriptor);
        errno = saved_errno;
        return -1;
    }
    return descriptor;
}

static void unlock_file(int descriptor)
{
    if (descriptor >= 0) {
        struct flock lock = {
            .l_type = F_UNLCK,
            .l_whence = SEEK_SET,
            .l_start = 0,
            .l_len = 0,
        };
        (void)fcntl(descriptor, F_SETLK, &lock);
        (void)close(descriptor);
    }
}

/* Returns 1 for a record, 0 for absence, and -1 for an unsafe/unreadable
 * path. The caller validates record contents before using or replacing it. */
static int read_record(int directory, const char *name, uint8_t **record_out,
                       size_t *length_out)
{
    int descriptor = -1;
    struct stat before;
    struct stat after;
    uint8_t *record = NULL;
    size_t offset = 0U;
    int result = -1;
    if (!record_out || !length_out) {
        errno = EINVAL;
        return -1;
    }
    *record_out = NULL;
    *length_out = 0U;
    descriptor = openat(directory, name,
        O_RDONLY | O_CLOEXEC | O_NOFOLLOW | O_NONBLOCK);
    if (descriptor < 0)
        return errno == ENOENT ? 0 : -1;
    if (fstat(descriptor, &before) != 0 || !S_ISREG(before.st_mode) ||
        before.st_uid != geteuid() || (before.st_mode & 077U) != 0U ||
        before.st_size < (off_t)save_header_bytes ||
        before.st_size > (off_t)max_record_bytes)
        goto cleanup;
    record = (uint8_t *)malloc((size_t)before.st_size);
    if (!record)
        goto cleanup;
    while (offset < (size_t)before.st_size) {
        const ssize_t count = read(descriptor, record + offset,
                                   (size_t)before.st_size - offset);
        if (count > 0) {
            offset += (size_t)count;
        } else if (count < 0 && errno == EINTR) {
            continue;
        } else {
            goto cleanup;
        }
    }
    {
        uint8_t extra;
        ssize_t count;
        do {
            count = read(descriptor, &extra, 1U);
        } while (count < 0 && errno == EINTR);
        if (count != 0 || fstat(descriptor, &after) != 0 ||
            after.st_dev != before.st_dev || after.st_ino != before.st_ino ||
            after.st_size != before.st_size)
            goto cleanup;
    }
    *record_out = record;
    *length_out = offset;
    record = NULL;
    result = 1;

cleanup:
    {
        const int saved_errno = errno != 0 ? errno : EIO;
        if (close(descriptor) != 0 && result == 1) {
            free(*record_out);
            *record_out = NULL;
            *length_out = 0U;
            result = -1;
        }
        free(record);
        if (result < 0)
            errno = saved_errno;
    }
    return result;
}

static bool validate_record(const uint8_t *record, size_t length,
                            const save_identity *identity,
                            const uint8_t **payload_out)
{
    uint8_t payload_digest[32];
    uint32_t profile_length;
    uint32_t configuration_length;
    uint32_t media_identity_length;
    uint64_t content_length;
    uint64_t media_extent;
    uint64_t payload_length;
    size_t expected_length;
    size_t profile_offset = save_header_bytes;
    size_t configuration_offset;
    size_t media_identity_offset;
    size_t payload_offset;
    if (payload_out)
        *payload_out = NULL;
    if (!record || !identity || length < save_header_bytes ||
        length > max_record_bytes || memcmp(record, save_magic, 8U) != 0 ||
        get_u32_be(record + 8U) != save_version ||
        get_u32_be(record + 12U) != save_header_bytes ||
        get_u32_be(record + 28U) != 0U)
        return false;
    profile_length = get_u32_be(record + 16U);
    configuration_length = get_u32_be(record + 20U);
    media_identity_length = get_u32_be(record + 24U);
    content_length = get_u64_be(record + 32U);
    media_extent = get_u64_be(record + 40U);
    payload_length = get_u64_be(record + 48U);
    if (profile_length == 0U || profile_length > max_profile_bytes ||
        configuration_length == 0U ||
        configuration_length > max_configuration_bytes ||
        media_identity_length == 0U ||
        media_identity_length > max_media_identity_bytes ||
        content_length != (uint64_t)identity->content_length ||
        media_extent != (uint64_t)identity->media_extent ||
        payload_length != (uint64_t)identity->media_extent)
        return false;
    expected_length = save_header_bytes + (size_t)profile_length +
                      (size_t)configuration_length +
                      (size_t)media_identity_length + (size_t)payload_length;
    if (expected_length != length)
        return false;
    configuration_offset = profile_offset + (size_t)profile_length;
    media_identity_offset = configuration_offset +
                            (size_t)configuration_length;
    payload_offset = media_identity_offset + (size_t)media_identity_length;
    if (profile_length != identity->profile_length ||
        memcmp(record + profile_offset, identity->profile,
               identity->profile_length) != 0 ||
        configuration_length != identity->configuration_length ||
        memcmp(record + configuration_offset, identity->configuration,
               identity->configuration_length) != 0 ||
        media_identity_length != identity->media_identity_length ||
        memcmp(record + media_identity_offset, identity->media_identity,
               identity->media_identity_length) != 0 ||
        memcmp(record + 56U, identity->content_digest, 32U) != 0 ||
        !digest_bytes(record + payload_offset, (size_t)payload_length,
                      payload_digest) ||
        memcmp(record + 88U, payload_digest, 32U) != 0)
        return false;
    if (payload_out)
        *payload_out = record + payload_offset;
    return true;
}

static uint8_t *encode_record(const save_identity *identity,
                             const uint8_t *payload, size_t *length_out)
{
    size_t length = 0U;
    size_t offset = save_header_bytes;
    uint8_t payload_digest[32];
    uint8_t *record = NULL;
    if (!identity || !payload || !length_out ||
        identity->profile_length > UINT32_MAX ||
        identity->configuration_length > UINT32_MAX ||
        identity->media_identity_length > UINT32_MAX ||
        identity->profile_length > SIZE_MAX - save_header_bytes ||
        identity->configuration_length > SIZE_MAX - save_header_bytes -
                                                identity->profile_length ||
        identity->media_identity_length > SIZE_MAX - save_header_bytes -
            identity->profile_length - identity->configuration_length ||
        identity->media_extent > SIZE_MAX - save_header_bytes -
            identity->profile_length - identity->configuration_length -
            identity->media_identity_length)
        return NULL;
    length = save_header_bytes + identity->profile_length +
             identity->configuration_length + identity->media_identity_length +
             identity->media_extent;
    if (length > max_record_bytes ||
        !digest_bytes(payload, identity->media_extent, payload_digest))
        return NULL;
    record = (uint8_t *)calloc(length, 1U);
    if (!record)
        return NULL;
    memcpy(record, save_magic, sizeof(save_magic));
    put_u32_be(record + 8U, save_version);
    put_u32_be(record + 12U, save_header_bytes);
    put_u32_be(record + 16U, (uint32_t)identity->profile_length);
    put_u32_be(record + 20U, (uint32_t)identity->configuration_length);
    put_u32_be(record + 24U, (uint32_t)identity->media_identity_length);
    put_u64_be(record + 32U, (uint64_t)identity->content_length);
    put_u64_be(record + 40U, (uint64_t)identity->media_extent);
    put_u64_be(record + 48U, (uint64_t)identity->media_extent);
    memcpy(record + 56U, identity->content_digest, 32U);
    memcpy(record + 88U, payload_digest, 32U);
    memcpy(record + offset, identity->profile, identity->profile_length);
    offset += identity->profile_length;
    memcpy(record + offset, identity->configuration,
           identity->configuration_length);
    offset += identity->configuration_length;
    memcpy(record + offset, identity->media_identity,
           identity->media_identity_length);
    offset += identity->media_identity_length;
    memcpy(record + offset, payload, identity->media_extent);
    *length_out = length;
    return record;
}

static bool copy_battery(const PlayerSession *session, uint8_t **payload_out,
                         lf_media_info *media_out, const char **error)
{
    uint8_t *payload = NULL;
    lf_media_info media = {.struct_size = sizeof(media)};
    lf_status status;
    *payload_out = NULL;
    memset(media_out, 0, sizeof(*media_out));
    if (!session || !session->dmg) {
        return true;
    }
    if (!session->instance || !session->content || session->content_size == 0U) {
        set_error(error, error_invalid_session);
        return false;
    }
    payload = (uint8_t *)malloc(max_media_bytes);
    if (!payload) {
        set_error(error, error_copy_media);
        return false;
    }
    status = lf_copy_media(session->instance, payload, max_media_bytes, &media);
    if (status == LF_UNSUPPORTED) {
        free(payload);
        return true;
    }
    if (status != LF_OK) {
        free(payload);
        set_error(error, status == LF_BUFFER_TOO_SMALL ? error_too_large
                                                       : error_copy_media);
        return false;
    }
    if (media.extent_bytes == 0U || media.extent_bytes > max_media_bytes ||
        !media.identity) {
        free(payload);
        set_error(error, error_copy_media);
        return false;
    }
    *payload_out = payload;
    *media_out = media;
    return true;
}

static bool same_digest(const uint8_t left[32], const uint8_t right[32])
{
    return memcmp(left, right, 32U) == 0;
}

static bool current_record_matches_baseline(int directory,
                                            const char *save_name,
                                            const save_identity *identity,
                                            const PlayerSave *save,
                                            bool *matches,
                                            const char **error)
{
    uint8_t *record = NULL;
    size_t record_length = 0U;
    uint8_t record_digest[32];
    const int read_status = read_record(directory, save_name, &record,
                                        &record_length);
    *matches = false;
    if (read_status < 0) {
        set_error(error, error_invalid_record);
        return false;
    }
    if (read_status == 0) {
        *matches = !save->baseline_present;
        return true;
    }
    if (!validate_record(record, record_length, identity, NULL) ||
        !digest_bytes(record, record_length, record_digest)) {
        free(record);
        set_error(error, error_invalid_record);
        return false;
    }
    *matches = save->baseline_present &&
               same_digest(record_digest, save->record_digest);
    free(record);
    return true;
}

bool player_save_restore(PlayerSave *save, const PlayerSession *session,
                         const char **error)
{
    uint8_t *payload = NULL;
    uint8_t *record = NULL;
    size_t record_length = 0U;
    const uint8_t *saved_payload = NULL;
    lf_media_info media = {.struct_size = sizeof(media)};
    save_identity identity;
    PlayerSave candidate = {0};
    char save_name[80];
    bool missing = false;
    int directory = -1;
    int read_status = 0;
    bool okay = false;

    set_error(error, NULL);
    if (!save || !session) {
        set_error(error, error_invalid_session);
        return false;
    }
    if (!session->dmg) {
        *save = (PlayerSave){0};
        return true;
    }
    if (!copy_battery(session, &payload, &media, error))
        return false;
    if (!payload) {
        *save = (PlayerSave){0};
        return true;
    }
    free(payload);
    payload = NULL;
    if (!build_identity(session, &media, &identity) ||
        !make_names(&identity, save_name, NULL)) {
        set_error(error, error_invalid_session);
        return false;
    }
    directory = open_store_directory(false, &missing);
    if (directory < 0) {
        if (missing) {
            candidate.baseline_bound = true;
            candidate.baseline_present = false;
            memcpy(candidate.identity_digest, identity.identity_digest, 32U);
            *save = candidate;
            return true;
        }
        set_error(error, error_save_directory);
        return false;
    }
    read_status = read_record(directory, save_name, &record, &record_length);
    if (read_status < 0) {
        set_error(error, error_invalid_record);
        goto cleanup;
    }
    if (read_status == 1) {
        if (!validate_record(record, record_length, &identity,
                             &saved_payload)) {
            set_error(error, error_invalid_record);
            goto cleanup;
        }
        if (lf_import_media(session->instance, media.identity, saved_payload,
                            media.extent_bytes) != LF_OK) {
            set_error(error, error_import);
            goto cleanup;
        }
        if (!digest_bytes(record, record_length, candidate.record_digest)) {
            set_error(error, error_invalid_record);
            goto cleanup;
        }
        candidate.baseline_present = true;
    }
    candidate.baseline_bound = true;
    memcpy(candidate.identity_digest, identity.identity_digest, 32U);
    okay = true;

cleanup:
    free(record);
    if (directory >= 0)
        (void)close(directory);
    if (okay)
        *save = candidate;
    return okay;
}

bool player_save_commit(PlayerSave *save, const PlayerSession *session,
                        const char **error)
{
    uint8_t *payload = NULL;
    uint8_t *record = NULL;
    uint8_t *staged_record = NULL;
    uint8_t new_record_digest[32];
    size_t record_length = 0U;
    size_t staged_read_length = 0U;
    const uint8_t *staged_payload = NULL;
    lf_media_info media = {.struct_size = sizeof(media)};
    save_identity identity;
    char save_name[80];
    char lock_name[80];
    char stage_name[128] = {0};
    bool missing = false;
    bool baseline_matches = false;
    bool owns_stage_name = false;
    bool okay = false;
    int directory = -1;
    int lock = -1;
    int stage = -1;
    unsigned int attempt = 0U;

    set_error(error, NULL);
    if (!save || !session) {
        set_error(error, error_invalid_session);
        return false;
    }
    if (!session->dmg)
        return true;
    if (!copy_battery(session, &payload, &media, error)) {
        if (!error || !*error)
            set_error(error, error_invalid_session);
        goto cleanup;
    }
    if (!payload) {
        *save = (PlayerSave){0};
        return true;
    }
    if (!save->baseline_bound) {
        set_error(error, error_invalid_session);
        goto cleanup;
    }
    if (!build_identity(session, &media, &identity) ||
        !make_names(&identity, save_name, lock_name)) {
        set_error(error, error_invalid_session);
        goto cleanup;
    }
    if (!same_digest(save->identity_digest, identity.identity_digest)) {
        set_error(error, error_save_conflict);
        goto cleanup;
    }
    directory = open_store_directory(true, &missing);
    if (directory < 0) {
        set_error(error, error_save_directory);
        goto cleanup;
    }
    lock = open_lock_file(directory, lock_name, true);
    if (lock < 0) {
        set_error(error, (errno == EACCES || errno == EAGAIN)
                              ? error_save_conflict : error_save_directory);
        goto cleanup;
    }
    if (!current_record_matches_baseline(directory, save_name, &identity, save,
                                         &baseline_matches, error))
        goto cleanup;
    if (!baseline_matches) {
        set_error(error, error_save_conflict);
        goto cleanup;
    }
    record = encode_record(&identity, payload, &record_length);
    if (!record || !digest_bytes(record, record_length, new_record_digest)) {
        set_error(error, error_write);
        goto cleanup;
    }
    for (attempt = 0U; attempt < 32U; ++attempt) {
        const unsigned long serial = (unsigned long)attempt;
        const int length = snprintf(stage_name, sizeof(stage_name),
            ".%s.%ld.%lu.tmp", save_name, (long)getpid(), serial);
        if (length < 0 || (size_t)length >= sizeof(stage_name)) {
            set_error(error, error_write);
            goto cleanup;
        }
        stage = openat(directory, stage_name,
            O_WRONLY | O_CREAT | O_EXCL | O_CLOEXEC | O_NOFOLLOW, 0600);
        if (stage >= 0) {
            owns_stage_name = true;
            break;
        }
        if (errno != EEXIST) {
            set_error(error, error_write);
            goto cleanup;
        }
    }
    if (stage < 0 || fchmod(stage, 0600) != 0) {
        set_error(error, error_write);
        goto cleanup;
    }
    {
        size_t offset = 0U;
        while (offset < record_length) {
            const ssize_t count = write(stage, record + offset,
                                        record_length - offset);
            if (count > 0) {
                offset += (size_t)count;
            } else if (count < 0 && errno == EINTR) {
                continue;
            } else {
                set_error(error, error_write);
                goto cleanup;
            }
        }
    }
    if (close(stage) != 0) {
        stage = -1;
        set_error(error, error_write);
        goto cleanup;
    }
    stage = -1;
    {
        const int stage_status = read_record(directory, stage_name,
                                             &staged_record,
                                             &staged_read_length);
        if (stage_status != 1 || staged_read_length != record_length ||
            memcmp(staged_record, record, record_length) != 0 ||
            !validate_record(staged_record, staged_read_length, &identity,
                             &staged_payload) ||
            memcmp(staged_payload, payload, media.extent_bytes) != 0) {
            set_error(error, error_write);
            goto cleanup;
        }
    }
    free(staged_record);
    staged_record = NULL;
    if (!current_record_matches_baseline(directory, save_name, &identity, save,
                                         &baseline_matches, error))
        goto cleanup;
    if (!baseline_matches) {
        set_error(error, error_save_conflict);
        goto cleanup;
    }
    if (renameat(directory, stage_name, directory, save_name) != 0) {
        set_error(error, error_write);
        goto cleanup;
    }
    owns_stage_name = false;
    save->baseline_bound = true;
    save->baseline_present = true;
    memcpy(save->identity_digest, identity.identity_digest, 32U);
    memcpy(save->record_digest, new_record_digest, 32U);
    okay = true;

cleanup:
    if (stage >= 0)
        (void)close(stage);
    if (directory >= 0 && owns_stage_name)
        (void)unlinkat(directory, stage_name, 0);
    unlock_file(lock);
    if (directory >= 0)
        (void)close(directory);
    free(staged_record);
    free(record);
    free(payload);
    return okay;
}
