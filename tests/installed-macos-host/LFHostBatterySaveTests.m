/* SPDX-License-Identifier: MIT */
#import "LFHostBatterySave.h"

#include <CommonCrypto/CommonDigest.h>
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

static void write_u32_be(uint8_t *destination, uint32_t value) {
  destination[0] = (uint8_t)(value >> 24U);
  destination[1] = (uint8_t)(value >> 16U);
  destination[2] = (uint8_t)(value >> 8U);
  destination[3] = (uint8_t)value;
}

static void write_u64_be(uint8_t *destination, uint64_t value) {
  for (size_t index = 0U; index < 8U; ++index) {
    destination[index] = (uint8_t)(value >> ((7U - index) * 8U));
  }
}

static NSData *sha256(NSData *data) {
  uint8_t digest[CC_SHA256_DIGEST_LENGTH];
  if (data == nil || data.length > (NSUInteger)UINT32_MAX ||
      CC_SHA256(data.bytes, (CC_LONG)data.length, digest) == NULL) {
    return nil;
  }
  return [NSData dataWithBytes:digest length:sizeof(digest)];
}

static NSString *hex(NSData *data) {
  const uint8_t *bytes = data.bytes;
  NSMutableString *result = [NSMutableString stringWithCapacity:data.length * 2U];
  for (NSUInteger index = 0U; index < data.length; ++index) {
    [result appendFormat:@"%02x", bytes[index]];
  }
  return result;
}

static NSMutableData *patterned_data(NSUInteger length, uint8_t multiplier,
                                     uint8_t offset) {
  NSMutableData *data = [NSMutableData dataWithLength:length];
  uint8_t *bytes = data.mutableBytes;
  for (NSUInteger index = 0U; index < length; ++index) {
    bytes[index] = (uint8_t)((index * multiplier + offset) & 0xFFU);
  }
  return data;
}

static NSData *legacy_dmg_golden_record(NSData *content, NSData *payload) {
  NSString *profile = @"gabbaboy-dmg-v1";
  NSString *configuration = @"gabbaboy-dmg-default";
  NSData *profileData = [profile dataUsingEncoding:NSUTF8StringEncoding];
  NSData *configurationData = [configuration dataUsingEncoding:NSUTF8StringEncoding];
  NSData *mediaData = [LFHostBatterySaveMediaIdentity
      dataUsingEncoding:NSUTF8StringEncoding];
  NSData *contentDigest = sha256(content);
  NSData *payloadDigest = sha256(payload);
  if (profileData == nil || configurationData == nil || mediaData == nil ||
      contentDigest.length != CC_SHA256_DIGEST_LENGTH ||
      payloadDigest.length != CC_SHA256_DIGEST_LENGTH) {
    return nil;
  }
  NSMutableData *record = [NSMutableData dataWithLength:112U];
  uint8_t *header = record.mutableBytes;
  static const uint8_t magic[8] = {'L', 'F', 'B', 'A', 'T', 'S', 'V', '1'};
  memcpy(header, magic, sizeof(magic));
  write_u32_be(header + 8U, 1U);
  write_u32_be(header + 12U, (uint32_t)profileData.length);
  write_u32_be(header + 16U, (uint32_t)configurationData.length);
  write_u32_be(header + 20U, (uint32_t)mediaData.length);
  write_u64_be(header + 24U, (uint64_t)content.length);
  write_u64_be(header + 32U, LFHostBatterySaveDMGExtent);
  write_u64_be(header + 40U, (uint64_t)payload.length);
  memcpy(header + 48U, contentDigest.bytes, CC_SHA256_DIGEST_LENGTH);
  memcpy(header + 80U, payloadDigest.bytes, CC_SHA256_DIGEST_LENGTH);
  [record appendData:profileData];
  [record appendData:configurationData];
  [record appendData:mediaData];
  [record appendData:payload];
  return record;
}

static int verify_legacy_dmg_golden(LFHostBatterySaveStore *store,
                                    NSURL *rootURL) {
  NSMutableData *content = patterned_data(32768U, 37U, 11U);
  NSMutableData *payload = patterned_data(LFHostBatterySaveDMGExtent, 13U, 5U);
  NSError *error = nil;
  LFHostBatterySaveIdentity *identity = [[LFHostBatterySaveIdentity alloc]
      initWithProfileID:@"gabbaboy-dmg-v1"
      configurationID:@"gabbaboy-dmg-default"
      contentBytes:content
      mediaIdentity:LFHostBatterySaveMediaIdentity
      mediaExtent:LFHostBatterySaveDMGExtent
      error:&error];
  NSData *golden = legacy_dmg_golden_record(content, payload);
  const BOOL exactGolden = identity != nil && error == nil && golden.length == 8367U &&
      [identity.fileKey isEqualToString:
          @"eb8294977944e6dbea723e2284ae4d13be907f4b0dfbf72789863bad7de93d51"] &&
      [hex(sha256(golden)) isEqualToString:
          @"36011f3876e5d63cb4119218326079c30a8ee3889511c72562660f27006199a8"];
  NSURL *recordURL = identity == nil ? nil : [rootURL URLByAppendingPathComponent:
      [identity.fileKey stringByAppendingPathExtension:@"lfsave"] isDirectory:NO];
  const BOOL staged = exactGolden &&
      [golden writeToURL:recordURL options:NSDataWritingWithoutOverwriting error:&error] &&
      error == nil;
  NSError *readError = nil;
  NSData *restored = staged ? [store readPayloadForIdentity:identity error:&readError] : nil;
  const BOOL reopened = staged && readError == nil && [restored isEqualToData:payload];
  NSMutableData *replacement = patterned_data(LFHostBatterySaveDMGExtent, 19U, 7U);
  NSError *writeError = nil;
  const BOOL updated = reopened && [store writePayload:replacement
                                            forIdentity:identity error:&writeError] &&
      writeError == nil;
  NSError *secondReadError = nil;
  NSData *secondRestore = updated
      ? [store readPayloadForIdentity:identity error:&secondReadError] : nil;
  return exactGolden && reopened && updated && secondReadError == nil &&
      [secondRestore isEqualToData:replacement]
      ? 0 : fail("pre-change DMG golden did not reopen and update through its legacy key");
}

typedef struct {
  const char *profile;
  const char *configuration;
  const char *media;
  NSUInteger extent;
} CoreWaveSaveTuple;

static const CoreWaveSaveTuple kCoreWaveSaveTuples[] = {
    {"cogmaster-sms-ntsc-v1", "sms2-export-ntsc-fm-off",
     "cogmaster-sms-sega-sram-v1", 32768U},
    {"cogmaster-gg-ntsc-v1", "gg-export-ntsc-native-fm-off",
     "cogmaster-gg-sega-eeprom-v1", 128U},
    {"genewhip-ntsc-v1", "genewhip-va3-ntsc-u-sram8k",
     "genewhip-sram8k-v1", 8192U},
};
static NSString *const kCoreWaveSaveFileKeys[] = {
    @"b222dbd6266d78ce4d817c65a90ab84186d31c163f796888029f3e10ea45b1ba",
    @"7c971ad69246a41d2c379a01fc0174379c6b9d0eb18485b1edf8f2779390b9c5",
    @"fde25a7b363a1074748907e6bb2907373e43f0ef39eb9c259049f4d49633e71b",
};

static LFHostBatterySaveIdentity *core_wave_identity(
    const CoreWaveSaveTuple *tuple, NSData *content, NSError **error) {
  return [[LFHostBatterySaveIdentity alloc]
      initWithProfileID:[NSString stringWithUTF8String:tuple->profile]
      configurationID:[NSString stringWithUTF8String:tuple->configuration]
      contentBytes:content
      mediaIdentity:[NSString stringWithUTF8String:tuple->media]
      mediaExtent:tuple->extent
      error:error];
}

static int run_core_wave_save_store(void) {
  char scratchTemplate[] = "/tmp/libfuturo-core-wave-save.XXXXXX";
  char *scratchPath = mkdtemp(scratchTemplate);
  if (scratchPath == NULL) return fail("core-wave scratch directory creation failed");
  NSURL *rootURL = [NSURL fileURLWithPath:
      [NSString stringWithUTF8String:scratchPath] isDirectory:YES];
  NSError *error = nil;
  LFHostBatterySaveStore *store = [[LFHostBatterySaveStore alloc]
      initWithRootURL:rootURL error:&error];
  NSMutableData *content = patterned_data(4097U, 29U, 17U);
  LFHostBatterySaveIdentity *identities[3] = {nil, nil, nil};
  NSMutableData *payloads[3] = {nil, nil, nil};
  BOOL valid = store != nil && error == nil;
  for (size_t index = 0U; index < 3U && valid; ++index) {
    identities[index] = core_wave_identity(&kCoreWaveSaveTuples[index], content, &error);
    payloads[index] = patterned_data(kCoreWaveSaveTuples[index].extent,
                                     (uint8_t)(index + 7U), (uint8_t)(index + 3U));
    valid = identities[index] != nil && error == nil &&
        payloads[index].length == kCoreWaveSaveTuples[index].extent &&
        [identities[index].fileKey isEqualToString:kCoreWaveSaveFileKeys[index]];
  }
  if (!valid) {
    (void)[[NSFileManager defaultManager] removeItemAtURL:rootURL error:nil];
    return fail("one of the exact battery-save allowlist tuples was rejected");
  }
  for (size_t left = 0U; left < 3U && valid; ++left) {
    for (size_t right = left + 1U; right < 3U; ++right) {
      if ([identities[left].fileKey isEqualToString:identities[right].fileKey]) valid = NO;
    }
  }
  NSError *invalidError = nil;
  LFHostBatterySaveIdentity *invalid = [[LFHostBatterySaveIdentity alloc]
      initWithProfileID:@"cogmaster-sms-ntsc-v1"
      configurationID:@"sms2-export-ntsc-fm-off"
      contentBytes:content
      mediaIdentity:@"cogmaster-gg-sega-eeprom-v1"
      mediaExtent:32768U
      error:&invalidError];
  valid = valid && invalid == nil && invalidError != nil;
  invalidError = nil;
  invalid = [[LFHostBatterySaveIdentity alloc]
      initWithProfileID:@"cogmaster-gg-ntsc-v1"
      configurationID:@"gg-export-ntsc-native-fm-on"
      contentBytes:content
      mediaIdentity:@"cogmaster-gg-sega-eeprom-v1"
      mediaExtent:128U
      error:&invalidError];
  valid = valid && invalid == nil && invalidError != nil;
  invalidError = nil;
  invalid = [[LFHostBatterySaveIdentity alloc]
      initWithProfileID:@"genewhip-ntsc-v1"
      configurationID:@"genewhip-va3-ntsc-u-sram8k"
      contentBytes:content
      mediaIdentity:@"genewhip-sram8k-v1"
      mediaExtent:8191U
      error:&invalidError];
  valid = valid && invalid == nil && invalidError != nil;
  invalidError = nil;
  invalid = [[LFHostBatterySaveIdentity alloc]
      initWithProfileID:@"gabbaboy-dmg-v1"
      configurationID:@"gabbaboy-dmg-default"
      contentBytes:content
      mediaIdentity:LFHostBatterySaveMediaIdentity
      mediaExtent:LFHostBatterySaveDMGExtent - 1U
      error:&invalidError];
  valid = valid && invalid == nil && invalidError != nil;
  invalidError = nil;
  invalid = [[LFHostBatterySaveIdentity alloc]
      initWithProfileID:@"cogmaster-sms-pal-v1"
      configurationID:@"sms2-export-ntsc-fm-off"
      contentBytes:content
      mediaIdentity:@"cogmaster-sms-sega-sram-v1"
      mediaExtent:32768U
      error:&invalidError];
  valid = valid && invalid == nil && invalidError != nil;

  NSMutableData *differentContent = [content mutableCopy];
  ((uint8_t *)differentContent.mutableBytes)[differentContent.length - 1U] ^= UINT8_C(1);
  NSError *differentContentError = nil;
  LFHostBatterySaveIdentity *differentContentIdentity =
      core_wave_identity(&kCoreWaveSaveTuples[0], differentContent,
                         &differentContentError);
  NSError *differentLengthError = nil;
  NSMutableData *differentLengthContent = [content mutableCopy];
  [differentLengthContent appendBytes:"\xA5" length:1U];
  LFHostBatterySaveIdentity *differentLengthIdentity =
      core_wave_identity(&kCoreWaveSaveTuples[0], differentLengthContent,
                         &differentLengthError);
  valid = valid && differentContentIdentity != nil && differentContentError == nil &&
      differentLengthIdentity != nil && differentLengthError == nil &&
      ![differentContentIdentity.fileKey isEqualToString:identities[0].fileKey] &&
      ![differentLengthIdentity.fileKey isEqualToString:identities[0].fileKey];

  NSData *originalRecords[3] = {nil, nil, nil};
  for (size_t index = 0U; index < 3U && valid; ++index) {
    NSError *writeError = nil;
    const BOOL wrote = [store writePayload:payloads[index]
                               forIdentity:identities[index] error:&writeError];
    NSError *readError = nil;
    NSData *restored = wrote ? [store readPayloadForIdentity:identities[index]
                                                       error:&readError] : nil;
    NSURL *recordURL = [rootURL URLByAppendingPathComponent:
        [identities[index].fileKey stringByAppendingPathExtension:@"lfsave"]
                                                  isDirectory:NO];
    originalRecords[index] = [NSData dataWithContentsOfURL:recordURL];
    const NSUInteger expectedRecordLength = 112U +
            [identities[index].profileID lengthOfBytesUsingEncoding:NSUTF8StringEncoding] +
            [identities[index].configurationID lengthOfBytesUsingEncoding:NSUTF8StringEncoding] +
            [identities[index].mediaIdentity lengthOfBytesUsingEncoding:NSUTF8StringEncoding] +
            identities[index].mediaExtent;
    valid = valid && wrote && writeError == nil && readError == nil &&
        [restored isEqualToData:payloads[index]] &&
        originalRecords[index].length == expectedRecordLength;
    if (!valid) {
      (void)fprintf(stderr,
          "host_dmg_battery_save: round-trip tuple=%zu wrote=%d write-error=%ld "
          "read-error=%ld restored=%lu record=%lu expected=%lu\n",
          index, wrote, (long)writeError.code, (long)readError.code,
          (unsigned long)restored.length, (unsigned long)originalRecords[index].length,
          (unsigned long)expectedRecordLength);
    }
  }
  if (!valid) {
    (void)[[NSFileManager defaultManager] removeItemAtURL:rootURL error:nil];
    return fail("a supported identity failed its exact-size atomic round trip");
  }

  NSURL *smsRecordURL = [rootURL URLByAppendingPathComponent:
      [identities[0].fileKey stringByAppendingPathExtension:@"lfsave"] isDirectory:NO];
  for (size_t badLength = 0U; badLength < 2U && valid; ++badLength) {
    NSUInteger length = badLength == 0U
        ? identities[0].mediaExtent - 1U : identities[0].mediaExtent + 1U;
    NSMutableData *wrongPayload = patterned_data(length, 5U, 9U);
    NSError *writeError = nil;
    const BOOL wrote = [store writePayload:wrongPayload forIdentity:identities[0]
                                     error:&writeError];
    NSData *after = [NSData dataWithContentsOfURL:smsRecordURL];
    valid = !wrote && writeError != nil && [after isEqualToData:originalRecords[0]];
  }
  NSData *versionA = nil;
  NSData *versionB = nil;
  NSError *versionError = nil;
  (void)[store readPayloadForIdentity:identities[0] recordVersion:&versionA error:&versionError];
  (void)[store readPayloadForIdentity:identities[0] recordVersion:&versionB error:&versionError];
  NSMutableData *newPayload = patterned_data(identities[0].mediaExtent, 31U, 41U);
  NSError *writerError = nil;
  const BOOL writerUpdated = valid && versionA != nil && versionB != nil &&
      [store writePayload:newPayload forIdentity:identities[0]
   expectedRecordVersion:versionA error:&writerError] && writerError == nil;
  NSData *afterWriter = [NSData dataWithContentsOfURL:smsRecordURL];
  NSMutableData *stalePayload = patterned_data(identities[0].mediaExtent, 43U, 2U);
  NSError *staleError = nil;
  const BOOL staleAccepted = [store writePayload:stalePayload forIdentity:identities[0]
                         expectedRecordVersion:versionB error:&staleError];
  NSData *afterStale = [NSData dataWithContentsOfURL:smsRecordURL];
  valid = valid && writerUpdated && !staleAccepted &&
      staleError.code == LFHostBatterySaveErrorConflict &&
      [afterStale isEqualToData:afterWriter];

  [LFHostBatterySaveStore failNextWriteBeforeRenameForTesting];
  NSError *failedWrite = nil;
  const BOOL unexpectedWrite = [store writePayload:stalePayload
                                        forIdentity:identities[0] error:&failedWrite];
  NSData *afterFailedWrite = [NSData dataWithContentsOfURL:smsRecordURL];
  valid = valid && !unexpectedWrite && failedWrite != nil &&
      [afterFailedWrite isEqualToData:afterWriter];
  [LFHostBatterySaveStore failNextReadbackAfterRenameForTesting];
  NSError *failedReadback = nil;
  const BOOL unexpectedReadback = [store writePayload:stalePayload
                                           forIdentity:identities[0] error:&failedReadback];
  NSData *afterFailedReadback = [NSData dataWithContentsOfURL:smsRecordURL];
  valid = valid && !unexpectedReadback && failedReadback != nil &&
      [afterFailedReadback isEqualToData:afterWriter];

  const NSUInteger tamperOffsets[] = {39U, 47U, 48U, 80U};
  for (size_t index = 0U;
       index < sizeof(tamperOffsets) / sizeof(tamperOffsets[0]) && valid; ++index) {
    NSMutableData *tampered = [afterWriter mutableCopy];
    ((uint8_t *)tampered.mutableBytes)[tamperOffsets[index]] ^= UINT8_C(1);
    valid = [tampered writeToURL:smsRecordURL
        options:NSDataWritingAtomic error:nil];
    NSError *tamperedReadError = nil;
    NSData *tamperedPayload = [store readPayloadForIdentity:identities[0]
                                                      error:&tamperedReadError];
    NSData *tamperedAfter = [NSData dataWithContentsOfURL:smsRecordURL];
    valid = valid && tamperedPayload == nil && tamperedReadError != nil &&
        [tamperedAfter isEqualToData:tampered];
  }
  NSMutableData *payloadTamper = [afterWriter mutableCopy];
  ((uint8_t *)payloadTamper.mutableBytes)[payloadTamper.length - 1U] ^= UINT8_C(1);
  valid = valid && [payloadTamper writeToURL:smsRecordURL
      options:NSDataWritingAtomic error:nil];
  NSError *tamperedPayloadError = nil;
  NSData *tamperedPayloadRead = [store readPayloadForIdentity:identities[0]
                                                        error:&tamperedPayloadError];
  NSData *payloadTamperAfter = [NSData dataWithContentsOfURL:smsRecordURL];
  valid = valid && tamperedPayloadRead == nil && tamperedPayloadError != nil &&
      [payloadTamperAfter isEqualToData:payloadTamper];
  valid = valid && [afterWriter writeToURL:smsRecordURL options:NSDataWritingAtomic error:nil];

  NSURL *ggRecordURL = [rootURL URLByAppendingPathComponent:
      [identities[1].fileKey stringByAppendingPathExtension:@"lfsave"] isDirectory:NO];
  valid = valid && [originalRecords[0] writeToURL:ggRecordURL
      options:NSDataWritingAtomic error:nil];
  NSError *foreignReadError = nil;
  NSData *foreignPayload = [store readPayloadForIdentity:identities[1]
                                                   error:&foreignReadError];
  NSData *foreignAfter = [NSData dataWithContentsOfURL:ggRecordURL];
  valid = valid && foreignPayload == nil && foreignReadError != nil &&
      [foreignAfter isEqualToData:originalRecords[0]] &&
      [originalRecords[1] writeToURL:ggRecordURL options:NSDataWritingAtomic error:nil];

  NSError *contentSubstitutionError = nil;
  NSData *contentSubstitutionRead = [store readPayloadForIdentity:differentContentIdentity
                                                            error:&contentSubstitutionError];
  valid = valid && contentSubstitutionRead == nil && contentSubstitutionError == nil;

  NSMutableData *recoveryPayload = patterned_data(identities[0].mediaExtent, 47U, 29U);
  NSError *recoveryWriteError = nil;
  const BOOL recoveryWrite = [store writePayload:recoveryPayload
                                      forIdentity:identities[0] error:&recoveryWriteError];
  NSError *recoveryReadError = nil;
  NSData *recovered = recoveryWrite
      ? [store readPayloadForIdentity:identities[0] error:&recoveryReadError] : nil;
  valid = valid && recoveryWrite && recoveryWriteError == nil &&
      recoveryReadError == nil && [recovered isEqualToData:recoveryPayload];

  LFHostBatterySaveStore *isolatedStore = [[LFHostBatterySaveStore alloc]
      initWithRootURL:[rootURL URLByAppendingPathComponent:@"isolated" isDirectory:YES]
                error:&error];
  NSError *isolatedReadError = nil;
  NSData *isolatedRead = [isolatedStore readPayloadForIdentity:identities[0]
                                                        error:&isolatedReadError];
  NSError *isolatedWriteError = nil;
  NSMutableData *isolatedPayload = patterned_data(identities[0].mediaExtent, 7U, 61U);
  const BOOL isolatedWrite = [isolatedStore writePayload:isolatedPayload
                                              forIdentity:identities[0]
                                                     error:&isolatedWriteError];
  NSError *primaryReadError = nil;
  NSData *primaryRead = [store readPayloadForIdentity:identities[0]
                                                error:&primaryReadError];
  valid = valid && isolatedStore != nil && isolatedRead == nil && isolatedReadError == nil &&
      isolatedWrite && isolatedWriteError == nil && primaryReadError == nil &&
      [primaryRead isEqualToData:recoveryPayload];

  if (!valid) {
    (void)[[NSFileManager defaultManager] removeItemAtURL:rootURL error:nil];
    return fail("short, stale, corrupt, root-isolated or failed replacement changed save bytes");
  }
  if (verify_legacy_dmg_golden(store, rootURL) != 0) {
    (void)[[NSFileManager defaultManager] removeItemAtURL:rootURL error:nil];
    return 1;
  }
  NSError *cleanupError = nil;
  if (![[NSFileManager defaultManager] removeItemAtURL:rootURL error:&cleanupError]) {
    return fail("core-wave scratch cleanup failed");
  }
  (void)printf("host_core_wave_save_store: tuples=sms,gg,genesis exact-extent=pass "
               "key-isolation=pass stale=preserved corruption=preserved "
               "failed-replacement=rollback golden-dmg=reopened result=pass\n");
  return 0;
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

static int run_legacy_dmg_battery_save_tests(void) {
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

int main(int argc, char **argv) {
  if (argc == 2 && argv[1] != NULL && strcmp(argv[1], "--core-wave") == 0) {
    return run_core_wave_save_store();
  }
  if (argc != 1) {
    return fail("unknown battery-save test mode");
  }
  return run_legacy_dmg_battery_save_tests();
}
