/* SPDX-License-Identifier: MIT */
#import "LFHostBatterySave.h"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>

@interface LFHostBatterySaveStore (Testing)
+ (void)failNextWriteBeforeRenameForTesting;
+ (void)failNextReadbackAfterRenameForTesting;
@end

static int fail(const char *message) {
  (void)fprintf(stderr, "host_dmg_battery_save: %s\n", message);
  return 1;
}

typedef NS_ENUM(NSUInteger, LFHostBatterySaveRecordMutation) {
  LFHostBatterySaveRecordMutationMagic,
  LFHostBatterySaveRecordMutationVersion,
  LFHostBatterySaveRecordMutationProfile,
  LFHostBatterySaveRecordMutationConfiguration,
  LFHostBatterySaveRecordMutationMedia,
  LFHostBatterySaveRecordMutationContentDigest,
  LFHostBatterySaveRecordMutationMediaExtent,
  LFHostBatterySaveRecordMutationPayloadExtent,
  LFHostBatterySaveRecordMutationPayloadDigest,
  LFHostBatterySaveRecordMutationTruncated,
  LFHostBatterySaveRecordMutationTrailing,
};

static NSMutableData *mutated_record(
    NSData *record, LFHostBatterySaveIdentity *identity,
    LFHostBatterySaveRecordMutation mutation) {
  NSMutableData *candidate = [record mutableCopy];
  uint8_t *bytes = candidate.mutableBytes;
  const NSUInteger profileLength = [identity.profileID
      lengthOfBytesUsingEncoding:NSUTF8StringEncoding];
  const NSUInteger configurationLength = [identity.configurationID
      lengthOfBytesUsingEncoding:NSUTF8StringEncoding];
  const NSUInteger mediaLength = [identity.mediaIdentity
      lengthOfBytesUsingEncoding:NSUTF8StringEncoding];
  const NSUInteger payloadOffset = 112U + profileLength +
      configurationLength + mediaLength;
  switch (mutation) {
  case LFHostBatterySaveRecordMutationMagic:
    bytes[0] ^= UINT8_C(1);
    break;
  case LFHostBatterySaveRecordMutationVersion:
    bytes[11] = UINT8_C(2);
    break;
  case LFHostBatterySaveRecordMutationProfile:
    bytes[112U] ^= UINT8_C(1);
    break;
  case LFHostBatterySaveRecordMutationConfiguration:
    bytes[112U + profileLength] ^= UINT8_C(1);
    break;
  case LFHostBatterySaveRecordMutationMedia:
    bytes[112U + profileLength + configurationLength] ^= UINT8_C(1);
    break;
  case LFHostBatterySaveRecordMutationContentDigest:
    bytes[48U] ^= UINT8_C(1);
    break;
  case LFHostBatterySaveRecordMutationMediaExtent:
    bytes[39U] = UINT8_C(1);
    break;
  case LFHostBatterySaveRecordMutationPayloadExtent:
    bytes[47U] = UINT8_C(1);
    break;
  case LFHostBatterySaveRecordMutationPayloadDigest:
    bytes[payloadOffset] ^= UINT8_C(1);
    break;
  case LFHostBatterySaveRecordMutationTruncated:
    [candidate setLength:candidate.length - 1U];
    break;
  case LFHostBatterySaveRecordMutationTrailing:
    [candidate appendBytes:"\0" length:1U];
    break;
  }
  return candidate;
}

static BOOL verify_record_refusal(
    LFHostBatterySaveStore *store, LFHostBatterySaveIdentity *identity,
    NSURL *recordURL, NSData *validRecord,
    LFHostBatterySaveRecordMutation mutation) {
  NSData *candidate = mutated_record(validRecord, identity, mutation);
  NSError *writeError = nil;
  if (![candidate writeToURL:recordURL options:NSDataWritingAtomic
                       error:&writeError] || writeError != nil) {
    return NO;
  }
  NSError *refusalError = nil;
  NSData *refused = [store readPayloadForIdentity:identity error:&refusalError];
  NSError *preserveError = nil;
  NSData *preserved = [NSData dataWithContentsOfURL:recordURL options:0U
                                             error:&preserveError];
  const BOOL refusedWithoutChangingBytes = refused == nil && refusalError != nil &&
      [preserved isEqualToData:candidate] && preserveError == nil;
  NSError *restoreError = nil;
  const BOOL restored = [validRecord writeToURL:recordURL
                                         options:NSDataWritingAtomic
                                           error:&restoreError];
  return refusedWithoutChangingBytes && restored && restoreError == nil;
}

int main(void) {
  char scratchTemplate[] = "/tmp/libfuturo-battery-save.XXXXXX";
  char *scratchPath = mkdtemp(scratchTemplate);
  if (scratchPath == NULL) {
    return fail("scratch directory creation failed");
  }
  NSURL *rootURL = [NSURL fileURLWithPath:
      [NSString stringWithUTF8String:scratchPath] isDirectory:YES];
  NSMutableData *content = [NSMutableData dataWithLength:32768U];
  uint8_t *contentBytes = content.mutableBytes;
  for (NSUInteger index = 0U; index < content.length; ++index) {
    contentBytes[index] = (uint8_t)((index * 37U + 11U) & 0xFFU);
  }
  NSMutableData *payload = [NSMutableData dataWithLength:LFHostBatterySaveDMGExtent];
  uint8_t *payloadBytes = payload.mutableBytes;
  for (NSUInteger index = 0U; index < payload.length; ++index) {
    payloadBytes[index] = (uint8_t)((index * 13U + 5U) & 0xFFU);
  }

  NSError *error = nil;
  LFHostBatterySaveIdentity *identity = [[LFHostBatterySaveIdentity alloc]
      initWithProfileID:@"gabbaboy-dmg-v1"
      configurationID:@"gabbaboy-dmg-default"
      contentBytes:content
      mediaIdentity:LFHostBatterySaveMediaIdentity
      mediaExtent:LFHostBatterySaveDMGExtent
      error:&error];
  LFHostBatterySaveStore *store = [[LFHostBatterySaveStore alloc]
      initWithRootURL:rootURL error:&error];
  if (identity == nil || store == nil || error != nil) {
    (void)[[NSFileManager defaultManager] removeItemAtURL:rootURL error:nil];
    return fail("identity or scratch store creation failed");
  }

  NSData *missingVersion = nil;
  NSData *missing = [store readPayloadForIdentity:identity
                                    recordVersion:&missingVersion
                                            error:&error];
  if (missing != nil || missingVersion != nil || error != nil) {
    (void)[[NSFileManager defaultManager] removeItemAtURL:rootURL error:nil];
    return fail("missing save did not select the default guest RAM");
  }
  if (![store writePayload:payload forIdentity:identity error:&error] ||
      error != nil) {
    (void)[[NSFileManager defaultManager] removeItemAtURL:rootURL error:nil];
    return fail("atomic save write failed");
  }
  NSData *restored = [store readPayloadForIdentity:identity error:&error];
  if (restored == nil || error != nil || ![restored isEqualToData:payload]) {
    (void)[[NSFileManager defaultManager] removeItemAtURL:rootURL error:nil];
    return fail("battery payload round trip failed");
  }

  NSURL *recordURL = [rootURL URLByAppendingPathComponent:
      [identity.fileKey stringByAppendingPathExtension:@"lfsave"]
                                                 isDirectory:NO];
  NSData *validRecord = [NSData dataWithContentsOfURL:recordURL options:0U
                                                error:&error];
  NSData *initialVersion = nil;
  NSData *initialPayload = [store readPayloadForIdentity:identity
                                           recordVersion:&initialVersion
                                                   error:&error];
  NSMutableData *newerPayload = [payload mutableCopy];
  ((uint8_t *)newerPayload.mutableBytes)[1] ^= UINT8_C(0x53);
  const BOOL newerWrite = initialPayload != nil && initialVersion != nil &&
      [store writePayload:newerPayload
              forIdentity:identity
       expectedRecordVersion:initialVersion
                      error:&error] && error == nil;
  NSData *versionAfterNewerWrite = nil;
  NSData *payloadAfterNewerWrite = [store readPayloadForIdentity:identity
                                                  recordVersion:&versionAfterNewerWrite
                                                          error:&error];
  NSData *recordAfterNewerWrite = [NSData dataWithContentsOfURL:recordURL
                                                        options:0U
                                                          error:&error];
  NSMutableData *stalePayload = [payload mutableCopy];
  ((uint8_t *)stalePayload.mutableBytes)[2] ^= UINT8_C(0x24);
  NSError *staleWriteError = nil;
  const BOOL staleWriteAccepted =
      [store writePayload:stalePayload
              forIdentity:identity
       expectedRecordVersion:initialVersion
                      error:&staleWriteError];
  NSData *recordAfterStaleWrite = [NSData dataWithContentsOfURL:recordURL
                                                         options:0U
                                                           error:&error];
  const BOOL staleSessionPreservedNewerSave = newerWrite &&
      [payloadAfterNewerWrite isEqualToData:newerPayload] &&
      versionAfterNewerWrite != nil && !staleWriteAccepted &&
      staleWriteError.code == LFHostBatterySaveErrorConflict &&
      [recordAfterStaleWrite isEqualToData:recordAfterNewerWrite] && error == nil;
  if (!staleSessionPreservedNewerSave) {
    (void)[[NSFileManager defaultManager] removeItemAtURL:rootURL error:nil];
    return fail("stale session replaced a newer committed battery save");
  }
  validRecord = recordAfterNewerWrite;
  NSMutableData *originalReplacementPayload = [newerPayload mutableCopy];
  const LFHostBatterySaveRecordMutation mutations[] = {
      LFHostBatterySaveRecordMutationMagic,
      LFHostBatterySaveRecordMutationVersion,
      LFHostBatterySaveRecordMutationProfile,
      LFHostBatterySaveRecordMutationConfiguration,
      LFHostBatterySaveRecordMutationMedia,
      LFHostBatterySaveRecordMutationContentDigest,
      LFHostBatterySaveRecordMutationMediaExtent,
      LFHostBatterySaveRecordMutationPayloadExtent,
      LFHostBatterySaveRecordMutationPayloadDigest,
      LFHostBatterySaveRecordMutationTruncated,
      LFHostBatterySaveRecordMutationTrailing,
  };
  if (validRecord == nil || error != nil) {
    (void)[[NSFileManager defaultManager] removeItemAtURL:rootURL error:nil];
    return fail("committed envelope read failed");
  }
  for (NSUInteger index = 0U;
       index < sizeof(mutations) / sizeof(mutations[0]); ++index) {
    if (!verify_record_refusal(store, identity, recordURL, validRecord,
                               mutations[index])) {
      (void)[[NSFileManager defaultManager] removeItemAtURL:rootURL error:nil];
      return fail("malformed or mismatched record was accepted or changed");
    }
  }

  if (unlink(recordURL.fileSystemRepresentation) != 0 ||
      mkfifo(recordURL.fileSystemRepresentation, S_IRUSR | S_IWUSR) != 0) {
    (void)[[NSFileManager defaultManager] removeItemAtURL:rootURL error:nil];
    return fail("special-file refusal setup failed");
  }
  NSError *fifoError = nil;
  NSData *fifoPayload = [store readPayloadForIdentity:identity error:&fifoError];
  const BOOL fifoRefused = fifoPayload == nil && fifoError != nil;
  (void)unlink(recordURL.fileSystemRepresentation);
  const BOOL restoredAfterFIFO =
      [validRecord writeToURL:recordURL options:NSDataWritingAtomic error:&error];
  if (!fifoRefused || !restoredAfterFIFO || error != nil) {
    (void)[[NSFileManager defaultManager] removeItemAtURL:rootURL error:nil];
    return fail("special save file blocked or changed the committed record");
  }

  NSMutableData *replacementPayload = [originalReplacementPayload mutableCopy];
  ((uint8_t *)replacementPayload.mutableBytes)[0] ^= UINT8_C(0x7F);
  [LFHostBatterySaveStore failNextWriteBeforeRenameForTesting];
  NSError *writeFailure = nil;
  const BOOL unexpectedWriteSuccess =
      [store writePayload:replacementPayload
              forIdentity:identity
                     error:&writeFailure];
  NSData *recordAfterFailure = [NSData dataWithContentsOfURL:recordURL
                                                      options:0U
                                                        error:&error];
  NSArray<NSURL *> *remainingFiles = [[NSFileManager defaultManager]
      contentsOfDirectoryAtURL:rootURL
      includingPropertiesForKeys:nil
                         options:0U
                           error:&error];
  if (unexpectedWriteSuccess || writeFailure == nil ||
      ![recordAfterFailure isEqualToData:validRecord] ||
      remainingFiles.count != 2U || error != nil) {
    (void)[[NSFileManager defaultManager] removeItemAtURL:rootURL error:nil];
    return fail("injected pre-rename failure changed or staged over the prior record");
  }

  [LFHostBatterySaveStore failNextReadbackAfterRenameForTesting];
  NSError *readbackFailure = nil;
  const BOOL unconfirmedWriteSucceeded =
      [store writePayload:replacementPayload
              forIdentity:identity
                     error:&readbackFailure];
  NSData *recordAfterReadbackFailure = [NSData dataWithContentsOfURL:recordURL
                                                              options:0U
                                                                error:&error];
  NSArray<NSURL *> *filesAfterRollback = [[NSFileManager defaultManager]
      contentsOfDirectoryAtURL:rootURL
      includingPropertiesForKeys:nil
                         options:0U
                           error:&error];
  if (unconfirmedWriteSucceeded || readbackFailure == nil ||
      ![recordAfterReadbackFailure isEqualToData:validRecord] ||
      filesAfterRollback.count != 2U || error != nil) {
    (void)[[NSFileManager defaultManager] removeItemAtURL:rootURL error:nil];
    return fail("failed post-rename readback did not restore the prior record");
  }

  NSMutableData *differentContent = [content mutableCopy];
  ((uint8_t *)differentContent.mutableBytes)[differentContent.length - 1U] ^= 1U;
  LFHostBatterySaveIdentity *differentIdentity =
      [[LFHostBatterySaveIdentity alloc]
          initWithProfileID:@"gabbaboy-dmg-v1"
          configurationID:@"gabbaboy-dmg-default"
          contentBytes:differentContent
          mediaIdentity:LFHostBatterySaveMediaIdentity
          mediaExtent:LFHostBatterySaveDMGExtent
          error:&error];
  NSData *differentMissing =
      [store readPayloadForIdentity:differentIdentity error:&error];
  if (differentIdentity == nil || differentMissing != nil || error != nil ||
      [identity.fileKey isEqualToString:differentIdentity.fileKey]) {
    (void)[[NSFileManager defaultManager] removeItemAtURL:rootURL error:nil];
    return fail("exact ROM identity did not isolate the save key");
  }
  [LFHostBatterySaveStore failNextReadbackAfterRenameForTesting];
  NSError *newRecordReadbackFailure = nil;
  const BOOL unconfirmedNewRecordSucceeded =
      [store writePayload:payload
              forIdentity:differentIdentity
                     error:&newRecordReadbackFailure];
  NSURL *differentRecordURL = [rootURL URLByAppendingPathComponent:
      [differentIdentity.fileKey stringByAppendingPathExtension:@"lfsave"]
                                                 isDirectory:NO];
  struct stat differentRecordStatus;
  const BOOL newRecordRemoved =
      lstat(differentRecordURL.fileSystemRepresentation,
            &differentRecordStatus) != 0 && errno == ENOENT;
  if (unconfirmedNewRecordSucceeded || newRecordReadbackFailure == nil ||
      !newRecordRemoved) {
    (void)[[NSFileManager defaultManager] removeItemAtURL:rootURL error:nil];
    return fail("failed post-rename readback left an unconfirmed first save");
  }

  NSError *cleanupError = nil;
  if (![[NSFileManager defaultManager] removeItemAtURL:rootURL
                                                error:&cleanupError]) {
    return fail("scratch directory cleanup failed");
  }
  (void)printf("host_dmg_battery_save: version=1 profile,configuration,rom,media="
               "checked extent=8192 roundtrip=pass rom-key=distinct "
               "malformed=11-preserved stale=preserved fifo=refused "
               "post-rename-readback=rollback-preserved "
               "write-failure=pre-rename-preserved "
               "missing=default result=pass\n");
  return 0;
}
