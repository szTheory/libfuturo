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
   physical (symlink-following-free) walk. A failed quarantine deletion restores
   the original directory name when possible. Non-bundle files and the root are
   never deleted. */
@interface LFHostDiagnosticsStore : NSObject

/* Real bundle directories directly beneath rootURL, sorted by bundle name
   (lexical ascending, so oldest first). A bundle is a current-user real
   directory with no group/other permission bits that contains a private
   regular manifest.json. Returns an empty array when the root is absent. */
+ (NSArray<NSURL *> *)bundleURLsUnderRootURL:(nullable NSURL *)rootURL;

/* YES only when manifest.json reads as status "complete" or "stopped-at-limit"
   through the bounded private read and no INCOMPLETE marker exists. Malformed,
   missing, or unknown manifests are classified incomplete. */
+ (BOOL)bundleURLIsFinalized:(NSURL *)bundleURL;

/* Removes oldest finalized bundles first until the bundle count is at most
   maximum, then oldest incomplete bundles only if the count is still over the
   cap. Protected URLs are never removed and still count toward the cap. Returns
   the number of bundles fully removed. An absent or empty root is a no-op that
   creates nothing. */
+ (NSUInteger)pruneRootURL:(NSURL *)rootURL
              leavingAtMost:(NSUInteger)maximum
                protecting:(nullable NSArray<NSURL *> *)protectedURLs;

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
