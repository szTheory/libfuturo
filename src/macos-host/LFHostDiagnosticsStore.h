/* SPDX-License-Identifier: MIT */
#ifndef LIBFUTURO_INSTALLED_MACOS_HOST_LFHOSTDIAGNOSTICSSTORE_H
#define LIBFUTURO_INSTALLED_MACOS_HOST_LFHOSTDIAGNOSTICSSTORE_H

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/* Foundation-only retention policy for the diagnostics root. The store never
   writes bundle bytes and never mutates a bundle in place: it enumerates real
   private bundle directories, classifies them finalized or incomplete from the
   bounded manifest read, and prunes whole directories oldest-first.

   Every check fails closed. A directory entry that is a symlink, a foreign
   file, or not private is skipped. A bundle is only removed after it has been
   renamed to a hidden quarantine and the quarantine has been deleted with a
   physical (symlink-following-free) walk. A failed quarantine deletion that
   removed nothing restores the original directory name; a partial delete stays
   under the hidden quarantine name. Delete-all and prune sweep such hidden
   quarantines first, so a later delete-all retry finishes the removal.
   Non-quarantine non-bundle files and the root are never deleted. */
@interface LFHostDiagnosticsStore : NSObject

/* Real bundle directories directly beneath rootURL, sorted by bundle name
   (lexical ascending, so oldest first). A bundle is a current-user real
   directory with no group/other permission bits that contains a private
   regular manifest.json. Returns an empty array when the root is absent. */
+ (NSArray<NSURL *> *)bundleURLsUnderRootURL:(nullable NSURL *)rootURL;

/* YES when delete-all has something to remove beneath rootURL: at least one
   real bundle directory, or a hidden partial-delete quarantine remnant left by
   an earlier failed removal. Returns NO for an absent root. */
+ (BOOL)hasDeletableDiagnosticsUnderRootURL:(nullable NSURL *)rootURL;

/* YES only when manifest.json reads as status "complete" or "stopped-at-limit"
   through the bounded private read and no INCOMPLETE marker exists. Malformed,
   missing, or unknown manifests are classified incomplete. */
+ (BOOL)bundleURLIsFinalized:(NSURL *)bundleURL;

/* Removes oldest finalized bundles first until the bundle count is at most
   maximum, then oldest incomplete bundles only if the count is still over the
   cap. Protected URLs are never removed and still count toward the cap. Returns
   the number of bundles fully removed. Hidden partial-delete quarantine
   remnants are swept first (they do not count toward the cap). An absent or
   empty root is a no-op that creates nothing. */
+ (NSUInteger)pruneRootURL:(NSURL *)rootURL
              leavingAtMost:(NSUInteger)maximum
                protecting:(nullable NSArray<NSURL *> *)protectedURLs;

/* Deletes every real bundle directory directly beneath rootURL, finalized and
   incomplete, sweeps any hidden partial-delete quarantine remnant, then removes
   the root only when it holds no non-dot entries. Each bundle is removed whole
   (rename to a hidden quarantine, physical walk), never following a symlink. A
   per-bundle failure does not abort the rest.

   Returns a dictionary with the unsigned-integer keys:
     removed           - bundles (and swept quarantine remnants) fully removed
     failed            - entries that could not be removed: an untouched bundle
                         remains in place, and a partially removed bundle remains
                         only as a hidden `.name.prune.*` quarantine that a later
                         delete-all retries and sweeps
     bytes             - summed logical st_size of regular files, counted only
                         for fully removed entries
     incomplete_removed - removed bundles that were not finalized
   An absent root is a no-op. Non-quarantine non-bundle files, private non-bundle
   directories, and the root itself are never removed recursively. */
+ (NSDictionary<NSString *, id> *)deleteAllBundlesUnderRootURL:
    (nullable NSURL *)rootURL;

#if defined(LF_MACOS_HOST_TESTING)
/* Forces the named bundles to fail deletion without being removed, exercising
   partial-failure reporting. Names are consumed only by delete-all, not prune. */
+ (void)setDeleteFailureBundleNamesForTesting:
    (nullable NSSet<NSString *> *)names;

/* Forces the named bundles to delete one file and then fail, leaving the
   half-deleted tree under its hidden quarantine name. Names are consumed only
   by delete-all. */
+ (void)setPartialDeletionFailureBundleNamesForTesting:
    (nullable NSSet<NSString *> *)names;

/* The same regular-file byte total the delete-all result reports for one
   bundle, so a journey can assert an exact announcement without re-deriving the
   walk. Returns 0 for a missing or unreadable bundle. */
+ (unsigned long long)regularFileByteTotalUnderBundleURLForTesting:
    (nullable NSURL *)bundleURL;
#endif

#if defined(LF_MACOS_HOST_TESTING)
/* Forces the next prune to fail the physical deletion of the quarantine for the
   bundle with this last-path-component name, exercising the restore-on-failure
   branch. Consumed once. */
+ (void)setPruneDeletionFailureBundleNameForTesting:
    (nullable NSString *)bundleName;
#endif

@end

NS_ASSUME_NONNULL_END

#endif
