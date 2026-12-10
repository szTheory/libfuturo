/* SPDX-License-Identifier: MIT */

#import "LFHostDiagnosticsStore.h"

#include <ctype.h>
#include <dirent.h>
#include <errno.h>
#include <fcntl.h>
#include <fts.h>
#include <stdio.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>

/* The store enumerates every entry so delete-all and prune never stop early
   on a large or cluttered root; only a fail-closed private-entry check and a
   bounded manifest read gate which entries count as bundles. */
static const off_t kLFStoreManifestMaxBytes = 512 * 1024;

#if defined(LF_MACOS_HOST_TESTING)
static NSString *gLFStoreForcedFailureBundleName = nil;
static NSSet<NSString *> *gLFStoreDeleteFailureBundleNames = nil;
static NSSet<NSString *> *gLFStorePartialFailureBundleNames = nil;
#endif

static BOOL lf_store_private_entry(NSString *path, BOOL requireDirectory) {
  struct stat info = {0};
  if (path.length == 0U ||
      lstat(path.fileSystemRepresentation, &info) != 0) {
    return NO;
  }
  if (S_ISLNK(info.st_mode) || info.st_uid != getuid() ||
      (info.st_mode & (mode_t)077) != 0) {
    return NO;
  }
  return requireDirectory ? S_ISDIR(info.st_mode) : S_ISREG(info.st_mode);
}

static NSData *lf_store_read_bounded_manifest(NSString *path) {
  int descriptor = open(path.fileSystemRepresentation,
                        O_RDONLY | O_NOFOLLOW | O_CLOEXEC);
  if (descriptor < 0) {
    return nil;
  }
  NSMutableData *data = nil;
  struct stat info = {0};
  if (fstat(descriptor, &info) == 0 && S_ISREG(info.st_mode) &&
      info.st_uid == getuid() && (info.st_mode & (mode_t)077) == 0 &&
      info.st_size > 0 && info.st_size <= kLFStoreManifestMaxBytes) {
    data = [NSMutableData dataWithLength:(NSUInteger)info.st_size];
    NSUInteger offset = 0U;
    while (offset < data.length) {
      const ssize_t count =
          read(descriptor, (uint8_t *)data.mutableBytes + offset,
               data.length - offset);
      if (count <= 0) {
        data = nil;
        break;
      }
      offset += (NSUInteger)count;
    }
  }
  (void)close(descriptor);
  return data;
}

/* Physically deletes a directory tree without ever following a symlink. FTS_
   PHYSICAL reports symlinks as leaf entries, which are unlinked as links.
   Reports through removedAny whether any entry was actually unlinked before a
   failure so the caller can tell a no-op failure from a partial one. */
static int lf_store_remove_tree(const char *path, BOOL *removedAny) {
  char *paths[2] = {(char *)path, NULL};
  FTS *stream = fts_open(paths, FTS_PHYSICAL | FTS_NOCHDIR, NULL);
  if (stream == NULL) {
    if (removedAny != NULL) {
      *removedAny = NO;
    }
    return -1;
  }
  int result = 0;
  BOOL anyRemoved = NO;
  FTSENT *entry = NULL;
  while ((entry = fts_read(stream)) != NULL) {
    switch (entry->fts_info) {
      case FTS_D:
        break;
      case FTS_DP:
        if (rmdir(entry->fts_accpath) != 0) {
          result = -1;
        } else {
          anyRemoved = YES;
        }
        break;
      case FTS_F:
      case FTS_SL:
      case FTS_SLNONE:
        if (unlink(entry->fts_accpath) != 0) {
          result = -1;
        } else {
          anyRemoved = YES;
        }
        break;
      case FTS_DNR:
      case FTS_ERR:
      case FTS_NS:
        result = -1;
        break;
      default:
        break;
    }
  }
  if (fts_close(stream) != 0) {
    result = -1;
  }
  if (removedAny != NULL) {
    *removedAny = anyRemoved;
  }
  return result;
}

static NSString *lf_store_quarantine_path(NSString *bundlePath) {
  static uint64_t counter = 0U;
  const uint64_t sequence =
      __atomic_add_fetch(&counter, 1U, __ATOMIC_RELAXED);
  NSString *parent = [bundlePath stringByDeletingLastPathComponent];
  NSString *name = bundlePath.lastPathComponent;
  NSString *hidden = [NSString
      stringWithFormat:@".%@.prune.%ld.%llu", name, (long)getpid(),
                       (unsigned long long)sequence];
  return [parent stringByAppendingPathComponent:hidden];
}

#if defined(LF_MACOS_HOST_TESTING)
static BOOL lf_store_consume_forced_failure(NSString *bundleName) {
  if (gLFStoreForcedFailureBundleName == nil ||
      ![gLFStoreForcedFailureBundleName isEqualToString:bundleName]) {
    return NO;
  }
  gLFStoreForcedFailureBundleName = nil;
  return YES;
}
#endif

/* Renames the bundle to a hidden quarantine, then deletes it physically. A
   failure that removed nothing restores the original name; a partial delete
   stays under the hidden quarantine name so a half-deleted tree never becomes
   an unenumerable, undeletable remnant under the bundle's real name. */
static BOOL lf_store_remove_bundle(NSString *bundlePath) {
  NSString *quarantine = lf_store_quarantine_path(bundlePath);
  if (rename(bundlePath.fileSystemRepresentation,
             quarantine.fileSystemRepresentation) != 0) {
    return NO;
  }
  BOOL forcedFailure = NO;
  BOOL partialFailure = NO;
#if defined(LF_MACOS_HOST_TESTING)
  forcedFailure = lf_store_consume_forced_failure(bundlePath.lastPathComponent);
  partialFailure =
      gLFStorePartialFailureBundleNames != nil &&
      [gLFStorePartialFailureBundleNames
          containsObject:bundlePath.lastPathComponent];
  if (partialFailure) {
    /* Simulate a tree removal that deleted some files before failing. */
    (void)unlink([[quarantine stringByAppendingPathComponent:@"manifest.json"]
                     fileSystemRepresentation]);
  }
#endif
  BOOL removed = NO;
  BOOL removedAny = partialFailure;
  if (!forcedFailure && !partialFailure) {
    removed = lf_store_remove_tree(quarantine.fileSystemRepresentation,
                                   &removedAny) == 0;
  }
  if (!removed) {
    if (!removedAny) {
      /* Nothing was deleted; restore the original name so the intact bundle
         remains enumerable and deletable. */
      (void)rename(quarantine.fileSystemRepresentation,
                   bundlePath.fileSystemRepresentation);
    }
    return NO;
  }
  return YES;
}

#if defined(LF_MACOS_HOST_TESTING)
static BOOL lf_store_delete_should_fail(NSString *bundleName) {
  return gLFStoreDeleteFailureBundleNames != nil &&
         [gLFStoreDeleteFailureBundleNames containsObject:bundleName];
}
#endif

/* Sums the logical st_size of every regular file in a bundle without following
   symlinks. Physical symlink entries are reported as leaves and contribute no
   regular-file bytes. */
static unsigned long long lf_store_measure_tree(const char *path) {
  char *paths[2] = {(char *)path, NULL};
  FTS *stream = fts_open(paths, FTS_PHYSICAL | FTS_NOCHDIR, NULL);
  if (stream == NULL) {
    return 0U;
  }
  unsigned long long total = 0U;
  FTSENT *entry = NULL;
  while ((entry = fts_read(stream)) != NULL) {
    if (entry->fts_info == FTS_F && entry->fts_statp != NULL &&
        entry->fts_statp->st_size > 0) {
      total += (unsigned long long)entry->fts_statp->st_size;
    }
  }
  (void)fts_close(stream);
  return total;
}

/* Quarantine names are `.<original>.prune.<pid>.<seq>` (see
   lf_store_quarantine_path). Recognizing the shape lets delete-all and prune
   sweep a partial-delete remnant that bundle enumeration skips as a dot entry,
   so a later delete-all retry actually finishes the removal. */
static BOOL lf_store_is_quarantine_name(const char *name) {
  if (name == NULL || name[0] != '.') {
    return NO;
  }
  const char *marker = strstr(name, ".prune.");
  if (marker == NULL || marker == name) {
    return NO;
  }
  const char *suffix = marker + strlen(".prune.");
  return isdigit((unsigned char)suffix[0]) != 0 &&
         strchr(suffix, '.') != NULL;
}

/* Removes every private hidden quarantine directory beneath rootPath. A
   partial-delete remnant is a real directory (never a symlink) owned by the
   current user with no group/other bits; lf_store_private_entry enforces that,
   and lf_store_remove_tree never follows a symlink. The root itself is never
   removed. Counts each fully removed remnant in *removed and each that survives
   in *failed; *bytes receives the logical regular-file bytes of removed
   remnants. Any pointer may be NULL. */
static void lf_store_sweep_quarantines(NSString *rootPath,
                                       NSUInteger *removed,
                                       NSUInteger *failed,
                                       unsigned long long *bytes) {
  if (!lf_store_private_entry(rootPath, YES)) {
    return;
  }
  DIR *directory = opendir(rootPath.fileSystemRepresentation);
  if (directory == NULL) {
    return;
  }
  NSMutableArray<NSString *> *paths = [NSMutableArray array];
  struct dirent *entry = NULL;
  while ((entry = readdir(directory)) != NULL) {
    if (!lf_store_is_quarantine_name(entry->d_name)) {
      continue;
    }
    NSString *name = [NSString stringWithUTF8String:entry->d_name];
    if (name.length == 0U) {
      continue;
    }
    NSString *path = [rootPath stringByAppendingPathComponent:name];
    if (lf_store_private_entry(path, YES)) {
      [paths addObject:path];
    }
  }
  (void)closedir(directory);
  for (NSString *path in paths) {
    const unsigned long long measured =
        lf_store_measure_tree(path.fileSystemRepresentation);
    BOOL removedAny = NO;
    if (lf_store_remove_tree(path.fileSystemRepresentation, &removedAny) == 0) {
      if (removed != NULL) {
        ++*removed;
      }
      if (bytes != NULL) {
        *bytes += measured;
      }
    } else if (failed != NULL) {
      ++*failed;
    }
  }
}

@implementation LFHostDiagnosticsStore

#if defined(LF_MACOS_HOST_TESTING)
+ (void)setPruneDeletionFailureBundleNameForTesting:
    (NSString *)bundleName {
  gLFStoreForcedFailureBundleName = [bundleName copy];
}
#endif

+ (NSArray<NSURL *> *)bundleURLsUnderRootURL:(NSURL *)rootURL {
  if (rootURL == nil || !lf_store_private_entry(rootURL.path, YES)) {
    return @[];
  }
  DIR *directory = opendir(rootURL.path.fileSystemRepresentation);
  if (directory == NULL) {
    return @[];
  }
  NSMutableArray<NSURL *> *matches = [NSMutableArray array];
  struct dirent *entry = NULL;
  while ((entry = readdir(directory)) != NULL) {
    const char *name = entry->d_name;
    if (name[0] == '.' || name[0] == '\0') {
      continue;
    }
    NSString *bundleName = [NSString stringWithUTF8String:name];
    if (bundleName.length == 0U) {
      continue;
    }
    NSString *bundlePath =
        [rootURL.path stringByAppendingPathComponent:bundleName];
    if (!lf_store_private_entry(bundlePath, YES)) {
      continue;
    }
    NSString *manifestPath =
        [bundlePath stringByAppendingPathComponent:@"manifest.json"];
    if (!lf_store_private_entry(manifestPath, NO)) {
      continue;
    }
    [matches addObject:[NSURL fileURLWithPath:bundlePath isDirectory:YES]];
  }
  (void)closedir(directory);
  [matches sortUsingComparator:^NSComparisonResult(NSURL *first,
                                                   NSURL *second) {
    return [first.lastPathComponent compare:second.lastPathComponent
                                    options:NSLiteralSearch];
  }];
  return [matches copy];
}

+ (BOOL)hasDeletableDiagnosticsUnderRootURL:(NSURL *)rootURL {
  if (rootURL == nil || !lf_store_private_entry(rootURL.path, YES)) {
    return NO;
  }
  if ([self bundleURLsUnderRootURL:rootURL].count > 0U) {
    return YES;
  }
  DIR *directory = opendir(rootURL.path.fileSystemRepresentation);
  if (directory == NULL) {
    return NO;
  }
  BOOL found = NO;
  struct dirent *entry = NULL;
  while ((entry = readdir(directory)) != NULL) {
    if (!lf_store_is_quarantine_name(entry->d_name)) {
      continue;
    }
    NSString *name = [NSString stringWithUTF8String:entry->d_name];
    if (name.length == 0U) {
      continue;
    }
    NSString *path = [rootURL.path stringByAppendingPathComponent:name];
    if (lf_store_private_entry(path, YES)) {
      found = YES;
      break;
    }
  }
  (void)closedir(directory);
  return found;
}

+ (BOOL)bundleURLIsFinalized:(NSURL *)bundleURL {
  if (bundleURL == nil) {
    return NO;
  }
  NSString *manifestPath =
      [bundleURL.path stringByAppendingPathComponent:@"manifest.json"];
  if (!lf_store_private_entry(manifestPath, NO)) {
    return NO;
  }
  NSData *manifestData = lf_store_read_bounded_manifest(manifestPath);
  if (manifestData == nil) {
    return NO;
  }
  id object = [NSJSONSerialization JSONObjectWithData:manifestData
                                              options:0
                                                error:NULL];
  if (![object isKindOfClass:[NSDictionary class]]) {
    return NO;
  }
  id status = ((NSDictionary *)object)[@"status"];
  if (![status isKindOfClass:[NSString class]]) {
    return NO;
  }
  const BOOL complete =
      [status isEqualToString:@"complete"] ||
      [status isEqualToString:@"stopped-at-limit"];
  if (!complete) {
    return NO;
  }
  struct stat marker = {0};
  if (lstat([[bundleURL.path stringByAppendingPathComponent:@"INCOMPLETE"]
                fileSystemRepresentation],
            &marker) == 0) {
    return NO;
  }
  return YES;
}

+ (NSUInteger)pruneRootURL:(NSURL *)rootURL
              leavingAtMost:(NSUInteger)maximum
                protecting:(NSArray<NSURL *> *)protectedURLs {
  if (rootURL == nil) {
    return 0U;
  }
  /* Finish any partial delete left behind under a hidden quarantine before
     applying the retention cap; a remnant is not a bundle for cap purposes. */
  lf_store_sweep_quarantines(rootURL.path, NULL, NULL, NULL);
  NSArray<NSURL *> *bundles = [self bundleURLsUnderRootURL:rootURL];
  if (bundles.count <= maximum) {
    return 0U;
  }
  NSUInteger excess = bundles.count - maximum;
  NSMutableSet<NSString *> *protectedPaths = [NSMutableSet set];
  for (NSURL *url in protectedURLs) {
    if (url == nil) {
      continue;
    }
    NSString *standard = [url.path stringByStandardizingPath];
    if (standard.length > 0U) {
      [protectedPaths addObject:standard];
    }
  }
  NSMutableArray<NSURL *> *finalized = [NSMutableArray array];
  NSMutableArray<NSURL *> *incomplete = [NSMutableArray array];
  for (NSURL *url in bundles) {
    if ([self bundleURLIsFinalized:url]) {
      [finalized addObject:url];
    } else {
      [incomplete addObject:url];
    }
  }
  NSUInteger removed = 0U;
  for (NSURL *url in finalized) {
    if (excess == 0U) {
      break;
    }
    if ([protectedPaths containsObject:[url.path stringByStandardizingPath]]) {
      continue;
    }
    if (lf_store_remove_bundle(url.path)) {
      ++removed;
      --excess;
    }
  }
  for (NSURL *url in incomplete) {
    if (excess == 0U) {
      break;
    }
    if ([protectedPaths containsObject:[url.path stringByStandardizingPath]]) {
      continue;
    }
    if (lf_store_remove_bundle(url.path)) {
      ++removed;
      --excess;
    }
  }
  return removed;
}

#if defined(LF_MACOS_HOST_TESTING)
+ (void)setDeleteFailureBundleNamesForTesting:
    (NSSet<NSString *> *)names {
  gLFStoreDeleteFailureBundleNames = [names copy];
}

+ (void)setPartialDeletionFailureBundleNamesForTesting:
    (NSSet<NSString *> *)names {
  gLFStorePartialFailureBundleNames = [names copy];
}

+ (unsigned long long)regularFileByteTotalUnderBundleURLForTesting:
    (NSURL *)bundleURL {
  if (bundleURL == nil) {
    return 0U;
  }
  return lf_store_measure_tree(bundleURL.path.fileSystemRepresentation);
}
#endif

+ (NSDictionary<NSString *, id> *)deleteAllBundlesUnderRootURL:
    (NSURL *)rootURL {
  NSUInteger removed = 0U;
  NSUInteger failed = 0U;
  NSUInteger incompleteRemoved = 0U;
  unsigned long long bytes = 0U;
  if (rootURL != nil) {
    /* Sweep a partial delete's hidden quarantine remnant first so a retry
       actually finishes that removal; the remnant then counts as removed. */
    lf_store_sweep_quarantines(rootURL.path, &removed, &failed, &bytes);
    NSArray<NSURL *> *bundles = [self bundleURLsUnderRootURL:rootURL];
    for (NSURL *bundleURL in bundles) {
      NSString *name = bundleURL.lastPathComponent;
      const unsigned long long bundleBytes =
          lf_store_measure_tree(bundleURL.path.fileSystemRepresentation);
      const BOOL finalized = [self bundleURLIsFinalized:bundleURL];
      BOOL deleted = NO;
#if defined(LF_MACOS_HOST_TESTING)
      if (lf_store_delete_should_fail(name)) {
        deleted = NO;
      } else
#endif
      {
        deleted = lf_store_remove_bundle(bundleURL.path);
      }
      if (deleted) {
        ++removed;
        bytes += bundleBytes;
        if (!finalized) {
          ++incompleteRemoved;
        }
      } else {
        ++failed;
      }
    }
    /* Remove the root only when it holds no non-dot entries. Never recurse
       into it: unknown files and directories keep it in place. */
    DIR *directory = opendir(rootURL.path.fileSystemRepresentation);
    if (directory != NULL) {
      BOOL empty = YES;
      struct dirent *entry = NULL;
      while ((entry = readdir(directory)) != NULL) {
        const char *entryName = entry->d_name;
        if (entryName[0] == '\0' ||
            (entryName[0] == '.' && entryName[1] == '\0') ||
            (entryName[0] == '.' && entryName[1] == '.' &&
             entryName[2] == '\0')) {
          continue;
        }
        empty = NO;
        break;
      }
      (void)closedir(directory);
      if (empty) {
        (void)rmdir(rootURL.path.fileSystemRepresentation);
      }
    }
  }
  return @{
    @"removed" : @(removed),
    @"failed" : @(failed),
    @"bytes" : @(bytes),
    @"incomplete_removed" : @(incompleteRemoved),
  };
}

@end
