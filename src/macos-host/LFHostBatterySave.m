/* SPDX-License-Identifier: MIT */
#import "LFHostBatterySave.h"

#include <CommonCrypto/CommonDigest.h>
#include <errno.h>
#include <fcntl.h>
#include <limits.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <sys/file.h>
#include <sys/stat.h>
#include <unistd.h>

const NSUInteger LFHostBatterySaveDMGExtent = 8192U;
NSString *const LFHostBatterySaveMediaIdentity =
    @"gabbaboy-dmg-mbc1-battery-v1";

NSString *const LFHostBatterySaveErrorDomain =
    @"org.libfuturo.player.battery-save";
const NSInteger LFHostBatterySaveErrorConflict = 5;
static const uint8_t kMagic[8] = {'L', 'F', 'B', 'A', 'T', 'S', 'V', '1'};
static const uint32_t kVersion = 1U;
static const size_t kHeaderLength = 112U;
static const size_t kMaxIdentityFieldLength = 256U;
static const size_t kMaxMediaIdentityLength = 128U;
static const size_t kMaximumBatterySaveExtent = 32768U;
static const size_t kMaximumRecordLength =
    kHeaderLength + kMaxIdentityFieldLength * 2U +
    kMaxMediaIdentityLength + kMaximumBatterySaveExtent;

#if defined(LF_HOST_BATTERY_SAVE_TESTING)
static BOOL gFailNextBatterySaveWriteBeforeRename = NO;
static BOOL gFailNextBatterySaveReadbackAfterRename = NO;
#endif

typedef NS_ENUM(NSInteger, LFHostBatterySaveErrorCode) {
  LFHostBatterySaveErrorInvalidIdentity = 1,
  LFHostBatterySaveErrorInvalidRecord = 2,
  LFHostBatterySaveErrorFilesystem = 3,
  LFHostBatterySaveErrorPayload = 4,
  LFHostBatterySaveErrorStaleRecord = 5,
};

static NSError *lf_battery_error(LFHostBatterySaveErrorCode code,
                                 NSString *description,
                                 int systemError) {
  NSMutableDictionary *userInfo = [NSMutableDictionary dictionaryWithObject:description
                                                                      forKey:NSLocalizedDescriptionKey];
  if (systemError != 0) {
    userInfo[NSUnderlyingErrorKey] = [NSError
        errorWithDomain:NSPOSIXErrorDomain
                   code:systemError
               userInfo:nil];
  }
  return [NSError errorWithDomain:LFHostBatterySaveErrorDomain
                             code:code
                         userInfo:userInfo];
}

static void lf_write_u32_be(uint8_t *destination, uint32_t value) {
  destination[0] = (uint8_t)(value >> 24U);
  destination[1] = (uint8_t)(value >> 16U);
  destination[2] = (uint8_t)(value >> 8U);
  destination[3] = (uint8_t)value;
}

static void lf_write_u64_be(uint8_t *destination, uint64_t value) {
  for (size_t index = 0U; index < 8U; ++index) {
    const unsigned shift = (unsigned)((7U - index) * 8U);
    destination[index] = (uint8_t)(value >> shift);
  }
}

static uint32_t lf_read_u32_be(const uint8_t *source) {
  return ((uint32_t)source[0] << 24U) |
         ((uint32_t)source[1] << 16U) |
         ((uint32_t)source[2] << 8U) | (uint32_t)source[3];
}

static uint64_t lf_read_u64_be(const uint8_t *source) {
  uint64_t value = 0U;
  for (size_t index = 0U; index < 8U; ++index) {
    value = (value << 8U) | (uint64_t)source[index];
  }
  return value;
}

static NSData *lf_digest(NSData *data) {
  if (data == nil || data.length > (NSUInteger)UINT32_MAX) {
    return nil;
  }
  uint8_t digest[CC_SHA256_DIGEST_LENGTH];
  if (CC_SHA256(data.bytes, (CC_LONG)data.length, digest) == NULL) {
    return nil;
  }
  return [NSData dataWithBytes:digest length:sizeof(digest)];
}

static BOOL lf_update(CC_SHA256_CTX *context, NSData *data) {
  return data != nil && data.length <= (NSUInteger)UINT32_MAX &&
         CC_SHA256_Update(context, data.bytes, (CC_LONG)data.length) == 1;
}

static NSData *lf_identity_key_digest(NSData *profileData,
                                      NSData *configurationData,
                                      NSData *contentBytes) {
  if (profileData == nil || configurationData == nil || contentBytes == nil ||
      profileData.length > (NSUInteger)UINT32_MAX ||
      configurationData.length > (NSUInteger)UINT32_MAX ||
      contentBytes.length > (NSUInteger)UINT32_MAX) {
    return nil;
  }
  uint8_t profileLength[8];
  uint8_t configurationLength[8];
  uint8_t contentLength[8];
  lf_write_u64_be(profileLength, (uint64_t)profileData.length);
  lf_write_u64_be(configurationLength, (uint64_t)configurationData.length);
  lf_write_u64_be(contentLength, (uint64_t)contentBytes.length);
  CC_SHA256_CTX context;
  uint8_t digest[CC_SHA256_DIGEST_LENGTH];
  if (CC_SHA256_Init(&context) != 1 ||
      CC_SHA256_Update(&context, profileLength, sizeof(profileLength)) != 1 ||
      !lf_update(&context, profileData) ||
      CC_SHA256_Update(&context, configurationLength,
                       sizeof(configurationLength)) != 1 ||
      !lf_update(&context, configurationData) ||
      CC_SHA256_Update(&context, contentLength, sizeof(contentLength)) != 1 ||
      !lf_update(&context, contentBytes) ||
      CC_SHA256_Final(digest, &context) != 1) {
    return nil;
  }
  return [NSData dataWithBytes:digest length:sizeof(digest)];
}

static BOOL lf_update_length_prefixed(CC_SHA256_CTX *context, NSData *data) {
  if (context == NULL || data == nil || data.length > (NSUInteger)UINT32_MAX) {
    return NO;
  }
  uint8_t length[8];
  lf_write_u64_be(length, (uint64_t)data.length);
  return CC_SHA256_Update(context, length, sizeof(length)) == 1 &&
      lf_update(context, data);
}

static NSData *lf_versioned_identity_key_digest(NSData *profileData,
                                                NSData *configurationData,
                                                NSData *contentBytes,
                                                NSData *mediaIdentityData,
                                                NSUInteger mediaExtent) {
  static const uint8_t domainBytes[] =
      "org.libfuturo.battery-save.identity.v2";
  NSData *domain = [NSData dataWithBytes:domainBytes length:sizeof(domainBytes) - 1U];
  uint8_t extentBytes[8];
  lf_write_u64_be(extentBytes, (uint64_t)mediaExtent);
  NSData *extentData = [NSData dataWithBytes:extentBytes length:sizeof(extentBytes)];
  if (profileData == nil || configurationData == nil || contentBytes == nil ||
      mediaIdentityData == nil || contentBytes.length > (NSUInteger)UINT32_MAX) {
    return nil;
  }
  CC_SHA256_CTX context;
  uint8_t digest[CC_SHA256_DIGEST_LENGTH];
  if (CC_SHA256_Init(&context) != 1 ||
      !lf_update_length_prefixed(&context, domain) ||
      !lf_update_length_prefixed(&context, profileData) ||
      !lf_update_length_prefixed(&context, configurationData) ||
      !lf_update_length_prefixed(&context, contentBytes) ||
      !lf_update_length_prefixed(&context, mediaIdentityData) ||
      !lf_update_length_prefixed(&context, extentData) ||
      CC_SHA256_Final(digest, &context) != 1) {
    return nil;
  }
  return [NSData dataWithBytes:digest length:sizeof(digest)];
}

static BOOL lf_identity_tuple_is_allowed(NSString *profileID,
                                        NSString *configurationID,
                                        NSString *mediaIdentity,
                                        NSUInteger mediaExtent) {
  if ([profileID isEqualToString:@"gabbaboy-dmg-v1"] &&
      [configurationID isEqualToString:@"gabbaboy-dmg-default"] &&
      [mediaIdentity isEqualToString:LFHostBatterySaveMediaIdentity] &&
      mediaExtent == LFHostBatterySaveDMGExtent) {
    return YES;
  }
  if ([profileID isEqualToString:@"cogmaster-sms-ntsc-v1"] &&
      [configurationID isEqualToString:@"sms2-export-ntsc-fm-off"] &&
      [mediaIdentity isEqualToString:@"cogmaster-sms-sega-sram-v1"] &&
      mediaExtent == 32768U) {
    return YES;
  }
  if ([profileID isEqualToString:@"cogmaster-gg-ntsc-v1"] &&
      [configurationID isEqualToString:@"gg-export-ntsc-native-fm-off"] &&
      [mediaIdentity isEqualToString:@"cogmaster-gg-sega-eeprom-v1"] &&
      mediaExtent == 128U) {
    return YES;
  }
  return [profileID isEqualToString:@"genewhip-ntsc-v1"] &&
      [configurationID isEqualToString:@"genewhip-va3-ntsc-u-sram8k"] &&
      [mediaIdentity isEqualToString:@"genewhip-sram8k-v1"] &&
      mediaExtent == 8192U;
}

static NSString *lf_hex_digest(NSData *digest) {
  const uint8_t *bytes = digest.bytes;
  NSMutableString *result = [NSMutableString stringWithCapacity:digest.length * 2U];
  for (NSUInteger index = 0U; index < digest.length; ++index) {
    [result appendFormat:@"%02x", bytes[index]];
  }
  return result;
}

static BOOL lf_read_all(int descriptor, uint8_t *destination, size_t length) {
  size_t offset = 0U;
  while (offset < length) {
    const ssize_t count = read(descriptor, destination + offset, length - offset);
    if (count > 0) {
      offset += (size_t)count;
    } else if (count < 0 && errno == EINTR) {
      continue;
    } else {
      return NO;
    }
  }
  return YES;
}

static BOOL lf_write_all(int descriptor, const uint8_t *bytes, size_t length) {
  size_t offset = 0U;
  while (offset < length) {
    const ssize_t count = write(descriptor, bytes + offset, length - offset);
    if (count > 0) {
      offset += (size_t)count;
    } else if (count < 0 && errno == EINTR) {
      continue;
    } else {
      return NO;
    }
  }
  return YES;
}

static NSData *lf_encode_record(LFHostBatterySaveIdentity *identity,
                                NSData *payload,
                                NSError **error) {
  if (identity == nil || payload.length != identity.mediaExtent ||
      payload.length > kMaximumBatterySaveExtent) {
    if (error != NULL) {
      *error = lf_battery_error(LFHostBatterySaveErrorPayload,
                                @"The battery payload has an invalid extent.", 0);
    }
    return nil;
  }
  NSData *profileData = [identity.profileID dataUsingEncoding:NSUTF8StringEncoding];
  NSData *configurationData =
      [identity.configurationID dataUsingEncoding:NSUTF8StringEncoding];
  NSData *mediaIdentityData =
      [identity.mediaIdentity dataUsingEncoding:NSUTF8StringEncoding];
  NSData *payloadDigest = lf_digest(payload);
  if (profileData.length == 0U ||
      profileData.length > kMaxIdentityFieldLength ||
      configurationData.length == 0U ||
      configurationData.length > kMaxIdentityFieldLength ||
      mediaIdentityData.length == 0U ||
      mediaIdentityData.length > kMaxMediaIdentityLength ||
      payloadDigest.length != CC_SHA256_DIGEST_LENGTH) {
    if (error != NULL) {
      *error = lf_battery_error(LFHostBatterySaveErrorInvalidIdentity,
                                @"The save identity could not be encoded.", 0);
    }
    return nil;
  }
  NSMutableData *record = [NSMutableData dataWithLength:kHeaderLength];
  uint8_t *header = record.mutableBytes;
  memcpy(header, kMagic, sizeof(kMagic));
  lf_write_u32_be(header + 8U, kVersion);
  lf_write_u32_be(header + 12U, (uint32_t)profileData.length);
  lf_write_u32_be(header + 16U, (uint32_t)configurationData.length);
  lf_write_u32_be(header + 20U, (uint32_t)mediaIdentityData.length);
  lf_write_u64_be(header + 24U, (uint64_t)identity.contentLength);
  lf_write_u64_be(header + 32U, (uint64_t)identity.mediaExtent);
  lf_write_u64_be(header + 40U, (uint64_t)payload.length);
  memcpy(header + 48U, identity.contentDigest.bytes,
         CC_SHA256_DIGEST_LENGTH);
  memcpy(header + 80U, payloadDigest.bytes, CC_SHA256_DIGEST_LENGTH);
  [record appendData:profileData];
  [record appendData:configurationData];
  [record appendData:mediaIdentityData];
  [record appendData:payload];
  return record;
}

static BOOL lf_validate_record(NSData *record,
                               LFHostBatterySaveIdentity *identity,
                               NSData **payloadOut,
                               NSError **error) {
  if (payloadOut != NULL) {
    *payloadOut = nil;
  }
  if (record.length < kHeaderLength || record.length > kMaximumRecordLength) {
    if (error != NULL) {
      *error = lf_battery_error(LFHostBatterySaveErrorInvalidRecord,
                                @"The existing battery save has an invalid size.", 0);
    }
    return NO;
  }
  const uint8_t *bytes = record.bytes;
  const uint32_t profileLength = lf_read_u32_be(bytes + 12U);
  const uint32_t configurationLength = lf_read_u32_be(bytes + 16U);
  const uint32_t mediaIdentityLength = lf_read_u32_be(bytes + 20U);
  const uint64_t contentLength = lf_read_u64_be(bytes + 24U);
  const uint64_t mediaExtent = lf_read_u64_be(bytes + 32U);
  const uint64_t payloadLength = lf_read_u64_be(bytes + 40U);
  if (memcmp(bytes, kMagic, sizeof(kMagic)) != 0 ||
      lf_read_u32_be(bytes + 8U) != kVersion ||
      profileLength == 0U || profileLength > kMaxIdentityFieldLength ||
      configurationLength == 0U ||
      configurationLength > kMaxIdentityFieldLength ||
      mediaIdentityLength == 0U ||
      mediaIdentityLength > kMaxMediaIdentityLength ||
      contentLength > UINT32_MAX || mediaExtent == 0U ||
      mediaExtent > kMaximumBatterySaveExtent ||
      payloadLength != mediaExtent ||
      (uint64_t)kHeaderLength + profileLength + configurationLength +
              mediaIdentityLength + payloadLength != (uint64_t)record.length) {
    if (error != NULL) {
      *error = lf_battery_error(LFHostBatterySaveErrorInvalidRecord,
                                @"The existing battery save is malformed or unsupported.", 0);
    }
    return NO;
  }
  const NSUInteger profileOffset = kHeaderLength;
  const NSUInteger configurationOffset = profileOffset + profileLength;
  const NSUInteger mediaIdentityOffset = configurationOffset + configurationLength;
  const NSUInteger payloadOffset = mediaIdentityOffset + mediaIdentityLength;
  NSData *profileData = [identity.profileID dataUsingEncoding:NSUTF8StringEncoding];
  NSData *configurationData =
      [identity.configurationID dataUsingEncoding:NSUTF8StringEncoding];
  NSData *mediaIdentityData =
      [identity.mediaIdentity dataUsingEncoding:NSUTF8StringEncoding];
  if (contentLength != (uint64_t)identity.contentLength ||
      mediaExtent != (uint64_t)identity.mediaExtent ||
      profileData.length != profileLength ||
      memcmp(bytes + profileOffset, profileData.bytes, profileLength) != 0 ||
      configurationData.length != configurationLength ||
      memcmp(bytes + configurationOffset, configurationData.bytes,
             configurationLength) != 0 ||
      mediaIdentityData.length != mediaIdentityLength ||
      memcmp(bytes + mediaIdentityOffset, mediaIdentityData.bytes,
             mediaIdentityLength) != 0 ||
      memcmp(bytes + 48U, identity.contentDigest.bytes,
             CC_SHA256_DIGEST_LENGTH) != 0) {
    if (error != NULL) {
      *error = lf_battery_error(LFHostBatterySaveErrorInvalidRecord,
                                @"The existing battery save belongs to different content or media.", 0);
    }
    return NO;
  }
  NSData *payload = [record subdataWithRange:NSMakeRange(payloadOffset,
                                                          (NSUInteger)payloadLength)];
  NSData *payloadDigest = lf_digest(payload);
  if (payloadDigest.length != CC_SHA256_DIGEST_LENGTH ||
      memcmp(bytes + 80U, payloadDigest.bytes, CC_SHA256_DIGEST_LENGTH) != 0) {
    if (error != NULL) {
      *error = lf_battery_error(LFHostBatterySaveErrorInvalidRecord,
                                @"The existing battery save failed its integrity check.", 0);
    }
    return NO;
  }
  if (payloadOut != NULL) {
    *payloadOut = payload;
  }
  return YES;
}

static NSData *lf_read_record(NSURL *url, NSError **error) {
  if (error != NULL) {
    *error = nil;
  }
  const char *path = url.fileSystemRepresentation;
  const int descriptor =
      open(path, O_RDONLY | O_CLOEXEC | O_NOFOLLOW | O_NONBLOCK);
  if (descriptor < 0) {
    const int savedError = errno;
    if (savedError == ENOENT) {
      return nil;
    }
    if (error != NULL) {
      *error = lf_battery_error(LFHostBatterySaveErrorFilesystem,
                                @"The existing battery save could not be read.",
                                savedError);
    }
    return nil;
  }
  struct stat status;
  if (fstat(descriptor, &status) != 0 || !S_ISREG(status.st_mode) ||
      status.st_size < (off_t)kHeaderLength ||
      status.st_size > (off_t)kMaximumRecordLength) {
    const int savedError = errno != 0 ? errno : EINVAL;
    (void)close(descriptor);
    if (error != NULL) {
      *error = lf_battery_error(LFHostBatterySaveErrorInvalidRecord,
                                @"The existing battery save has an invalid file type or size.",
                                savedError);
    }
    return nil;
  }
  NSMutableData *record = [NSMutableData dataWithLength:(NSUInteger)status.st_size];
  const BOOL readOkay = lf_read_all(descriptor, record.mutableBytes,
                                    (size_t)status.st_size);
  const int closeStatus = close(descriptor);
  if (!readOkay || closeStatus != 0) {
    const int savedError = errno != 0 ? errno : EIO;
    if (error != NULL) {
      *error = lf_battery_error(LFHostBatterySaveErrorFilesystem,
                                @"The existing battery save could not be read completely.",
                                savedError);
    }
    return nil;
  }
  return record;
}

static int lf_acquire_store_lock(NSURL *rootURL, NSError **error) {
  NSURL *lockURL = [rootURL URLByAppendingPathComponent:@".battery-save.lock"
                                           isDirectory:NO];
  const int descriptor = open(lockURL.fileSystemRepresentation,
                               O_RDWR | O_CREAT | O_CLOEXEC | O_NOFOLLOW |
                                   O_NONBLOCK,
                               S_IRUSR | S_IWUSR);
  if (descriptor < 0) {
    const int savedError = errno;
    if (error != NULL) {
      *error = lf_battery_error(LFHostBatterySaveErrorFilesystem,
                                @"The local battery-save lock could not be opened.",
                                savedError);
    }
    return -1;
  }
  struct stat status;
  if (fstat(descriptor, &status) != 0 || !S_ISREG(status.st_mode) ||
      fchmod(descriptor, S_IRUSR | S_IWUSR) != 0) {
    const int savedError = errno != 0 ? errno : EINVAL;
    (void)close(descriptor);
    if (error != NULL) {
      *error = lf_battery_error(LFHostBatterySaveErrorFilesystem,
                                @"The local battery-save lock is not a private regular file.",
                                savedError);
    }
    return -1;
  }
  while (flock(descriptor, LOCK_EX) != 0) {
    if (errno == EINTR) {
      continue;
    }
    const int savedError = errno;
    (void)close(descriptor);
    if (error != NULL) {
      *error = lf_battery_error(LFHostBatterySaveErrorFilesystem,
                                @"The local battery-save lock could not be acquired.",
                                savedError);
    }
    return -1;
  }
  return descriptor;
}

static void lf_release_store_lock(int descriptor) {
  if (descriptor >= 0) {
    (void)flock(descriptor, LOCK_UN);
    (void)close(descriptor);
  }
}

static BOOL lf_restore_prior_record(NSURL *rootURL, NSURL *recordURL,
                                    LFHostBatterySaveIdentity *identity,
                                    NSData *priorRecord, NSError **error) {
  if (priorRecord == nil) {
    if (unlink(recordURL.fileSystemRepresentation) != 0 && errno != ENOENT) {
      const int savedError = errno;
      if (error != NULL) {
        *error = lf_battery_error(LFHostBatterySaveErrorFilesystem,
                                  @"The unconfirmed battery save could not be removed.",
                                  savedError);
      }
      return NO;
    }
    struct stat status;
    if (lstat(recordURL.fileSystemRepresentation, &status) == 0 ||
        errno != ENOENT) {
      if (error != NULL) {
        *error = lf_battery_error(LFHostBatterySaveErrorFilesystem,
                                  @"The unconfirmed battery save remains present.", EIO);
      }
      return NO;
    }
    return YES;
  }

  NSString *stageName = [NSString stringWithFormat:@".%@.rollback.XXXXXX",
                                                   identity.fileKey];
  NSURL *stageURL = [rootURL URLByAppendingPathComponent:stageName
                                             isDirectory:NO];
  char *stagePath = strdup(stageURL.fileSystemRepresentation);
  if (stagePath == NULL) {
    if (error != NULL) {
      *error = lf_battery_error(LFHostBatterySaveErrorFilesystem,
                                @"A battery-save rollback path could not be allocated.", ENOMEM);
    }
    return NO;
  }
  const int descriptor = mkstemp(stagePath);
  if (descriptor < 0) {
    const int savedError = errno;
    free(stagePath);
    if (error != NULL) {
      *error = lf_battery_error(LFHostBatterySaveErrorFilesystem,
                                @"A battery-save rollback file could not be created.",
                                savedError);
    }
    return NO;
  }
  (void)fchmod(descriptor, S_IRUSR | S_IWUSR);
  const BOOL wrotePrior =
      lf_write_all(descriptor, priorRecord.bytes, (size_t)priorRecord.length);
  const int writeError = wrotePrior ? 0 : errno;
  const int closeStatus = close(descriptor);
  const int closeError = closeStatus == 0 ? 0 : errno;
  NSError *stageError = nil;
  NSData *stagedPrior = wrotePrior && closeStatus == 0
      ? lf_read_record([NSURL fileURLWithFileSystemRepresentation:stagePath
                                                    isDirectory:NO
                                                  relativeToURL:nil],
                       &stageError)
      : nil;
  NSData *stagedPayload = nil;
  const BOOL stageValid = stagedPrior != nil &&
      lf_validate_record(stagedPrior, identity, &stagedPayload, &stageError) &&
      [stagedPrior isEqualToData:priorRecord];
  if (!stageValid) {
    (void)unlink(stagePath);
    free(stagePath);
    if (error != NULL) {
      const int savedError = writeError != 0 ? writeError
          : (closeError != 0 ? closeError
                             : (stageError != nil ? (int)stageError.code : EIO));
      *error = lf_battery_error(LFHostBatterySaveErrorFilesystem,
                                @"The prior battery save could not be staged for rollback.",
                                savedError);
    }
    return NO;
  }
  if (rename(stagePath, recordURL.fileSystemRepresentation) != 0) {
    const int savedError = errno;
    (void)unlink(stagePath);
    free(stagePath);
    if (error != NULL) {
      *error = lf_battery_error(LFHostBatterySaveErrorFilesystem,
                                @"The prior battery save could not be restored.",
                                savedError);
    }
    return NO;
  }
  free(stagePath);
  NSError *restoreError = nil;
  NSData *restoredRecord = lf_read_record(recordURL, &restoreError);
  NSData *restoredPayload = nil;
  if (restoredRecord == nil ||
      !lf_validate_record(restoredRecord, identity, &restoredPayload,
                          &restoreError) ||
      ![restoredRecord isEqualToData:priorRecord]) {
    if (error != NULL) {
      *error = restoreError != nil ? restoreError
          : lf_battery_error(LFHostBatterySaveErrorFilesystem,
                             @"The prior battery save failed rollback readback.", EIO);
    }
    return NO;
  }
  return YES;
}

@implementation LFHostBatterySaveIdentity

- (nullable instancetype)initWithProfileID:(NSString *)profileID
                             configurationID:(NSString *)configurationID
                               contentBytes:(NSData *)contentBytes
                               mediaIdentity:(NSString *)mediaIdentity
                                  mediaExtent:(NSUInteger)mediaExtent
                                       error:(NSError **)error {
  if (error != NULL) {
    *error = nil;
  }
  NSData *profileData = [profileID dataUsingEncoding:NSUTF8StringEncoding];
  NSData *configurationData =
      [configurationID dataUsingEncoding:NSUTF8StringEncoding];
  NSData *contentDigest = lf_digest(contentBytes);
  NSData *mediaIdentityData = [mediaIdentity dataUsingEncoding:NSUTF8StringEncoding];
  const BOOL isLegacyDMG =
      [profileID isEqualToString:@"gabbaboy-dmg-v1"] &&
      [configurationID isEqualToString:@"gabbaboy-dmg-default"] &&
      [mediaIdentity isEqualToString:LFHostBatterySaveMediaIdentity] &&
      mediaExtent == LFHostBatterySaveDMGExtent;
  NSData *keyDigest = isLegacyDMG
      ? lf_identity_key_digest(profileData, configurationData, contentBytes)
      : lf_versioned_identity_key_digest(profileData, configurationData,
                                         contentBytes, mediaIdentityData,
                                         mediaExtent);
  if (!lf_identity_tuple_is_allowed(profileID, configurationID,
                                    mediaIdentity, mediaExtent) ||
      contentBytes.length == 0U || contentBytes.length > (NSUInteger)UINT32_MAX ||
      profileData.length > kMaxIdentityFieldLength ||
      configurationData.length > kMaxIdentityFieldLength ||
      mediaIdentityData.length == 0U ||
      mediaIdentityData.length > kMaxMediaIdentityLength ||
      contentDigest.length != CC_SHA256_DIGEST_LENGTH ||
      keyDigest.length != CC_SHA256_DIGEST_LENGTH) {
    if (error != NULL) {
      *error = lf_battery_error(LFHostBatterySaveErrorInvalidIdentity,
                                @"The selected content does not support local battery saves.", 0);
    }
    return nil;
  }
  self = [super init];
  if (self != nil) {
    _profileID = [profileID copy];
    _configurationID = [configurationID copy];
    _mediaIdentity = [mediaIdentity copy];
    _contentDigest = contentDigest;
    _contentLength = contentBytes.length;
    _mediaExtent = mediaExtent;
    _fileKey = lf_hex_digest(keyDigest);
  }
  return self;
}

@end

@implementation LFHostBatterySaveStore

#if defined(LF_HOST_BATTERY_SAVE_TESTING)
+ (void)failNextWriteBeforeRenameForTesting {
  @synchronized([LFHostBatterySaveStore class]) {
    gFailNextBatterySaveWriteBeforeRename = YES;
  }
}
+ (void)failNextReadbackAfterRenameForTesting {
  @synchronized([LFHostBatterySaveStore class]) {
    gFailNextBatterySaveReadbackAfterRename = YES;
  }
}
#endif

- (nullable instancetype)initWithRootURL:(NSURL *)rootURL error:(NSError **)error {
  if (error != NULL) {
    *error = nil;
  }
  if (!rootURL.isFileURL || rootURL.path.length == 0U) {
    if (error != NULL) {
      *error = lf_battery_error(LFHostBatterySaveErrorInvalidIdentity,
                                @"The local battery-save directory is invalid.", EINVAL);
    }
    return nil;
  }
  self = [super init];
  if (self != nil) {
    _rootURL = [rootURL URLByStandardizingPath];
  }
  return self;
}

+ (nullable instancetype)applicationStoreWithError:(NSError **)error {
  NSString *applicationSupport =
      NSSearchPathForDirectoriesInDomains(NSApplicationSupportDirectory,
                                          NSUserDomainMask, YES).firstObject;
  if (applicationSupport.length == 0U) {
    if (error != NULL) {
      *error = lf_battery_error(LFHostBatterySaveErrorFilesystem,
                                @"The application-support directory is unavailable.", ENOENT);
    }
    return nil;
  }
  NSURL *rootURL = [[NSURL fileURLWithPath:applicationSupport isDirectory:YES]
      URLByAppendingPathComponent:@"org.libfuturo.player" isDirectory:YES];
  rootURL = [rootURL URLByAppendingPathComponent:@"Battery Saves"
                                      isDirectory:YES];
  return [[self alloc] initWithRootURL:rootURL error:error];
}

- (NSURL *)recordURLForIdentity:(LFHostBatterySaveIdentity *)identity {
  NSString *filename = [identity.fileKey stringByAppendingPathExtension:@"lfsave"];
  return [self.rootURL URLByAppendingPathComponent:filename isDirectory:NO];
}

- (nullable NSData *)readPayloadForIdentity:(LFHostBatterySaveIdentity *)identity
                                      error:(NSError **)error {
  return [self readPayloadForIdentity:identity recordVersion:NULL error:error];
}

- (nullable NSData *)readPayloadForIdentity:(LFHostBatterySaveIdentity *)identity
                               recordVersion:(NSData **)recordVersion
                                      error:(NSError **)error {
  if (recordVersion != NULL) {
    *recordVersion = nil;
  }
  if (error != NULL) {
    *error = nil;
  }
  if (identity == nil) {
    if (error != NULL) {
      *error = lf_battery_error(LFHostBatterySaveErrorInvalidIdentity,
                                @"The battery-save identity is missing.", EINVAL);
    }
    return nil;
  }
  NSError *readError = nil;
  NSData *record = lf_read_record([self recordURLForIdentity:identity], &readError);
  if (record == nil) {
    if (error != NULL) {
      *error = readError;
    }
    return nil;
  }
  NSData *payload = nil;
  if (!lf_validate_record(record, identity, &payload, &readError)) {
    if (error != NULL) {
      *error = readError;
    }
    return nil;
  }
  if (recordVersion != NULL) {
    *recordVersion = lf_digest(record);
    if (*recordVersion == nil) {
      if (error != NULL) {
        *error = lf_battery_error(LFHostBatterySaveErrorInvalidRecord,
                                  @"The existing battery save version could not be checked.", EIO);
      }
      return nil;
    }
  }
  return payload;
}

- (BOOL)writePayload:(NSData *)payload
        forIdentity:(LFHostBatterySaveIdentity *)identity
               error:(NSError **)error {
  NSData *recordVersion = nil;
  NSError *readError = nil;
  (void)[self readPayloadForIdentity:identity
                       recordVersion:&recordVersion
                               error:&readError];
  if (readError != nil) {
    if (error != NULL) {
      *error = readError;
    }
    return NO;
  }
  return [self writePayload:payload
                forIdentity:identity
       expectedRecordVersion:recordVersion
                       error:error];
}

- (BOOL)writePayload:(NSData *)payload
        forIdentity:(LFHostBatterySaveIdentity *)identity
 expectedRecordVersion:(NSData *)recordVersion
               error:(NSError **)error {
  if (error != NULL) {
    *error = nil;
  }
  NSError *recordError = nil;
  NSData *record = lf_encode_record(identity, payload, &recordError);
  if (record == nil) {
    if (error != NULL) {
      *error = recordError;
    }
    return NO;
  }
  NSError *directoryError = nil;
  if (![[NSFileManager defaultManager]
          createDirectoryAtURL:self.rootURL
   withIntermediateDirectories:YES
                    attributes:nil
                         error:&directoryError]) {
    if (error != NULL) {
      *error = lf_battery_error(LFHostBatterySaveErrorFilesystem,
                                @"The local battery-save directory could not be created.",
                                (int)directoryError.code);
    }
    return NO;
  }
  int lockDescriptor = lf_acquire_store_lock(self.rootURL, error);
  if (lockDescriptor < 0) {
    return NO;
  }
  BOOL success = NO;
  char *stagePath = NULL;
  int descriptor = -1;
  NSString *stageName = nil;
  NSURL *stageURL = nil;
  NSURL *recordURL = [self recordURLForIdentity:identity];
  NSError *currentReadError = nil;
  NSError *stageReadError = nil;
  NSError *reopenError = nil;
  NSData *currentRecord = nil;
  NSData *currentVersion = nil;
  NSData *staged = nil;
  NSData *stagedPayload = nil;
  NSData *reopened = nil;
  NSData *reopenedPayload = nil;
  currentRecord = lf_read_record(recordURL, &currentReadError);
  if (currentRecord == nil && currentReadError != nil) {
    if (error != NULL) {
      *error = currentReadError;
    }
    goto cleanup;
  }
  currentVersion = currentRecord != nil ? lf_digest(currentRecord) : nil;
  if (currentRecord != nil && currentVersion == nil) {
    if (error != NULL) {
      *error = lf_battery_error(LFHostBatterySaveErrorInvalidRecord,
                                @"The existing battery save version could not be checked.", EIO);
    }
    goto cleanup;
  }
  const BOOL sameVersion =
      (currentVersion == nil && recordVersion == nil) ||
      [currentVersion isEqualToData:recordVersion];
  if (!sameVersion) {
    if (error != NULL) {
      *error = lf_battery_error(
          LFHostBatterySaveErrorStaleRecord,
          @"A newer battery save was written by another player session.", 0);
    }
    goto cleanup;
  }

  stageName = [NSString stringWithFormat:@".%@.stage.XXXXXX",
                                         identity.fileKey];
  stageURL = [self.rootURL URLByAppendingPathComponent:stageName
                                           isDirectory:NO];
  stagePath = strdup(stageURL.fileSystemRepresentation);
  if (stagePath == NULL) {
    if (error != NULL) {
      *error = lf_battery_error(LFHostBatterySaveErrorFilesystem,
                                @"A temporary battery-save path could not be allocated.", ENOMEM);
    }
    goto cleanup;
  }
  descriptor = mkstemp(stagePath);
  if (descriptor < 0) {
    const int savedError = errno;
    if (error != NULL) {
      *error = lf_battery_error(LFHostBatterySaveErrorFilesystem,
                                @"A temporary battery save could not be created.",
                                savedError);
    }
    goto cleanup;
  }
  (void)fchmod(descriptor, S_IRUSR | S_IWUSR);
#if defined(LF_HOST_BATTERY_SAVE_TESTING)
  BOOL injectWriteFailure = NO;
  @synchronized([LFHostBatterySaveStore class]) {
    injectWriteFailure = gFailNextBatterySaveWriteBeforeRename;
    gFailNextBatterySaveWriteBeforeRename = NO;
  }
#else
  const BOOL injectWriteFailure = NO;
#endif
  const BOOL writeOkay = !injectWriteFailure &&
      lf_write_all(descriptor, record.bytes, (size_t)record.length);
  const int writeError = injectWriteFailure ? EIO : (writeOkay ? 0 : errno);
  const int closeStatus = close(descriptor);
  descriptor = -1;
  const int closeError = closeStatus == 0 ? 0 : errno;
  if (writeOkay && closeStatus == 0) {
    staged = lf_read_record([NSURL fileURLWithFileSystemRepresentation:stagePath
                                                          isDirectory:NO
                                                        relativeToURL:nil],
                            &stageReadError);
  }
  const BOOL stageValid = staged != nil &&
      lf_validate_record(staged, identity, &stagedPayload, &stageReadError) &&
      [stagedPayload isEqualToData:payload] && [staged isEqualToData:record];
  int failure = writeError != 0 ? writeError : closeError;
  if (!writeOkay || closeStatus != 0 || !stageValid) {
    if (failure == 0) {
      failure = stageReadError != nil ? (int)stageReadError.code : EIO;
    }
    if (error != NULL) {
      *error = lf_battery_error(LFHostBatterySaveErrorFilesystem,
                                @"The staged battery save could not be validated.",
                                failure);
    }
    goto cleanup;
  }
  if (rename(stagePath, recordURL.fileSystemRepresentation) != 0) {
    const int savedError = errno;
    if (error != NULL) {
      *error = lf_battery_error(LFHostBatterySaveErrorFilesystem,
                                @"The staged battery save could not replace the previous record.",
                                savedError);
    }
    goto cleanup;
  }
  free(stagePath);
  stagePath = NULL;

#if defined(LF_HOST_BATTERY_SAVE_TESTING)
  BOOL injectReadbackFailure = NO;
  @synchronized([LFHostBatterySaveStore class]) {
    injectReadbackFailure = gFailNextBatterySaveReadbackAfterRename;
    gFailNextBatterySaveReadbackAfterRename = NO;
  }
  if (injectReadbackFailure) {
    reopenError = lf_battery_error(LFHostBatterySaveErrorFilesystem,
                                   @"Injected battery-save readback failure.", EIO);
  } else
#endif
  {
    reopened = lf_read_record(recordURL, &reopenError);
  }
  if (reopened == nil ||
      !lf_validate_record(reopened, identity, &reopenedPayload, &reopenError) ||
      ![reopened isEqualToData:record] ||
      ![reopenedPayload isEqualToData:payload]) {
    NSError *verificationError = reopenError;
    NSError *rollbackError = nil;
    if (!lf_restore_prior_record(self.rootURL, recordURL, identity,
                                 currentRecord, &rollbackError)) {
      if (error != NULL) {
        *error = rollbackError;
      }
      goto cleanup;
    }
    if (error != NULL) {
      *error = verificationError != nil ? verificationError
          : lf_battery_error(LFHostBatterySaveErrorFilesystem,
                             @"The replaced battery save failed readback verification.", EIO);
    }
    goto cleanup;
  }
  success = YES;

cleanup:
  if (descriptor >= 0) {
    (void)close(descriptor);
  }
  if (stagePath != NULL) {
    (void)unlink(stagePath);
    free(stagePath);
  }
  lf_release_store_lock(lockDescriptor);
  return success;
}

@end
