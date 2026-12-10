/* SPDX-License-Identifier: MIT */

#import "LFHostDiagnosticsStore.h"

#include <dirent.h>
#include <errno.h>
#include <fcntl.h>
#include <fts.h>
#include <stdio.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>

/* Mirrors the host's read-only incomplete scan: a fail-closed private-entry
   check and a bounded manifest read. Provenance: the same rules are used in
   src/macos-host/LFHostApplication.m for the recovery scan. */
static const NSUInteger kLFStoreScanMaxEntries = 100U;
static const off_t kLFStoreManifestMaxBytes = 512 * 1024;

#if defined(LF_MACOS_HOST_TESTING)
static NSString *gLFStoreForcedFailureBundleName = nil;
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
   PHYSICAL reports symlinks as leaf entries, which are unlinked as links. */
static int lf_store_remove_tree(const char *path) {
  char *paths[2] = {(char *)path, NULL};
  FTS *stream = fts_open(paths, FTS_PHYSICAL | FTS_NOCHDIR, NULL);
  if (stream == NULL) {
    return -1;
  }
  int result = 0;
  FTSENT *entry = NULL;
  while ((entry = fts_read(stream)) != NULL) {
    switch (entry->fts_info) {
      case FTS_D:
        break;
      case FTS_DP:
        if (rmdir(entry->fts_accpath) != 0) {
          result = -1;
        }
        break;
      case FTS_F:
      case FTS_SL:
      case FTS_SLNONE:
        if (unlink(entry->fts_accpath) != 0) {
          result = -1;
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

/* Renames the bundle to a hidden quarantine, then deletes it physically. On a
   failed deletion the original name is restored when possible, so a partial
   delete never remains under the bundle's real name. */
static BOOL lf_store_remove_bundle(NSString *bundlePath) {
  NSString *quarantine = lf_store_quarantine_path(bundlePath);
  if (rename(bundlePath.fileSystemRepresentation,
             quarantine.fileSystemRepresentation) != 0) {
    return NO;
  }
  BOOL forcedFailure = NO;
#if defined(LF_MACOS_HOST_TESTING)
  forcedFailure = lf_store_consume_forced_failure(bundlePath.lastPathComponent);
#endif
  BOOL removed = NO;
  if (!forcedFailure) {
    removed = lf_store_remove_tree(quarantine.fileSystemRepresentation) == 0;
  }
  if (!removed) {
    (void)rename(quarantine.fileSystemRepresentation,
                 bundlePath.fileSystemRepresentation);
    return NO;
  }
  return YES;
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
  NSUInteger seen = 0U;
  struct dirent *entry = NULL;
  while ((entry = readdir(directory)) != NULL &&
         seen < kLFStoreScanMaxEntries) {
    ++seen;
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

@end
