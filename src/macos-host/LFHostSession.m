/* SPDX-License-Identifier: MIT */
#import "LFHost.h"
#import "LFContentReader.h"
#import "LFAudioOutput.h"
#import "LFHostBatterySave.h"
#import "LFHostCapture.h"
#if defined(LF_HOST_COLECOLOCO)
#include "colecoloco_adapter.h"
#endif
#if defined(LF_HOST_TWENTYSIXHUNDO)
#include "twentysixhundo_adapter.h"
#endif
#if defined(LF_HOST_SESSION_TESTING)
#import "LFHostSessionTesting.h"
#endif
#if defined(LF_HOST_DIAGNOSTICS)
#import "LFHostDiagnostics.h"
#endif
#import <CommonCrypto/CommonDigest.h>

#include "LFHostAudioMetadata.h"
#include <libfuturo/libfuturo.h>

#include <inttypes.h>
#include <limits.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

#if defined(LF_HOST_SESSION_TESTING) && defined(LF_HOST_DIAGNOSTICS)
#define LF_HOST_SESSION_OBSERVE(owner, ...)                                 \
  do {                                                                      \
    if ((owner)->_diagnosticsObserver != nil) {                             \
      (owner)->_diagnosticsObserver(__VA_ARGS__);                           \
    }                                                                       \
    if ((owner)->_observer != nil) {                                        \
      (owner)->_observer(__VA_ARGS__);                                      \
    }                                                                       \
  } while (0)
#define LF_HOST_SESSION_HAS_OBSERVER(owner)                                 \
  ((owner)->_diagnosticsObserver != nil || (owner)->_observer != nil)
#elif defined(LF_HOST_DIAGNOSTICS)
#define LF_HOST_SESSION_OBSERVE(owner, ...)                                 \
  do {                                                                      \
    if ((owner)->_diagnosticsObserver != nil) {                             \
      (owner)->_diagnosticsObserver(__VA_ARGS__);                           \
    }                                                                       \
  } while (0)
#define LF_HOST_SESSION_HAS_OBSERVER(owner)                                 \
  ((owner)->_diagnosticsObserver != nil)
#elif defined(LF_HOST_SESSION_TESTING)
#define LF_HOST_SESSION_OBSERVE(owner, ...)                                 \
  do {                                                                      \
    if ((owner)->_observer != nil) {                                        \
      (owner)->_observer(__VA_ARGS__);                                      \
    }                                                                       \
  } while (0)
#define LF_HOST_SESSION_HAS_OBSERVER(owner) ((owner)->_observer != nil)
#else
#define LF_HOST_SESSION_OBSERVE(owner, ...) ((void)0)
#define LF_HOST_SESSION_HAS_OBSERVER(owner) NO
#endif

NSString *const LFHostSessionErrorDomain =
    @"org.libfuturo.installed-host.session";
NSString *const LFHostSessionCoreStatusKey = @"lf_core_status";

NSString *LFHostContentOpenAlertMessage(NSError *error, BOOL experimentalNES) {
  if (![error.domain isEqualToString:LFHostSessionErrorDomain]) {
    return nil;
  }
  NSNumber *coreStatus = error.userInfo[LFHostSessionCoreStatusKey];
  const BOOL coreResourceFailure =
      (error.code == LFHostSessionErrorCreate ||
       error.code == LFHostSessionErrorLoad) &&
      [coreStatus isKindOfClass:NSNumber.class] &&
      coreStatus.intValue == LF_RESOURCE_EXHAUSTED;
  if (error.code == LFHostSessionErrorContentAllocation ||
      (experimentalNES &&
       (error.code == LFHostSessionErrorOutputAllocation ||
        coreResourceFailure))) {
    return @"The player could not allocate the resources needed to open this file. Close other apps and try again.";
  }
#if defined(LF_HOST_COLECOLOCO)
  if (error.code == LFHostSessionErrorColecoFirmwareMissing) {
    return @"Choose an 8 KiB ColecoVision firmware file from File > Choose ColecoVision Firmware… before opening a .col cartridge.";
  }
  if (error.code == LFHostSessionErrorColecoFirmwareExtent) {
    return @"The selected ColecoVision firmware must be exactly 8 KiB. Choose a complete firmware file and try again.";
  }
  if (error.code == LFHostSessionErrorColecoCartridgeExtent) {
    return @"The selected ColecoVision cartridge must be a flat 8, 16, 24, or 32 KiB .col image.";
  }
#endif
  if (experimentalNES) {
    switch (error.code) {
      case LFHostSessionErrorContentExtent:
        return @"The selected file has an invalid size or file type. Choose a complete .nes cartridge and try again.";
      case LFHostSessionErrorContentChanged:
        return @"The selected file changed while the player was reading it. Wait until it stops changing, then try again.";
      case LFHostSessionErrorReader:
        return @"The selected file could not be read by the player. Check file access and try again.";
    }
  }
  return nil;
}

#if defined(LF_HOST_DIAGNOSTICS)
NSString *LFHostFailureStageForOpenError(NSError *error) {
  if (![error.domain isEqualToString:LFHostSessionErrorDomain]) {
    return nil;
  }
  const BOOL hasCoreStatus =
      [error.userInfo[LFHostSessionCoreStatusKey] isKindOfClass:NSNumber.class];
  switch (error.code) {
    case LFHostSessionErrorReader:
    case LFHostSessionErrorContentTooLarge:
    case LFHostSessionErrorContentExtent:
    case LFHostSessionErrorContentChanged:
    case LFHostSessionErrorContentAllocation:
      return LFHostDiagnosticsFailureStageContentRead;
    case LFHostSessionErrorProfile:
    case LFHostSessionErrorUnsupportedCGB:
      return LFHostDiagnosticsFailureStageProfileRejection;
    case LFHostSessionErrorLoad:
      /* A load failure that reached a core instance carries a core status and
         is a session-create failure; one rejected before creation (malformed or
         unmatched content) is a profile rejection. */
      return hasCoreStatus ? LFHostDiagnosticsFailureStageSessionCreate
                           : LFHostDiagnosticsFailureStageProfileRejection;
    case LFHostSessionErrorCreate:
    case LFHostSessionErrorOutputAllocation:
      return LFHostDiagnosticsFailureStageSessionCreate;
    default:
      /* Advance, Scheduler, PlaybackStopped, InvalidRequest, and unknown codes
         stay off the session-independent record (D-08). */
      return nil;
  }
}
#endif

static NSError *lf_session_error(LFHostSessionErrorCode code,
                                 NSString *description,
                                 NSNumber *coreStatus,
                                 NSError *underlyingError) {
  NSMutableDictionary *userInfo = [NSMutableDictionary dictionaryWithObject:description
                                                                      forKey:NSLocalizedDescriptionKey];
  if (coreStatus != nil) {
    userInfo[LFHostSessionCoreStatusKey] = coreStatus;
  }
  if (underlyingError != nil) {
    userInfo[NSUnderlyingErrorKey] = underlyingError;
  }
  return [NSError errorWithDomain:LFHostSessionErrorDomain
                             code:code
                         userInfo:userInfo];
}

static NSError *lf_session_content_read_error(NSError *underlyingError,
                                               BOOL experimentalNES) {
  if (underlyingError.code == LFContentReaderErrorAllocation) {
    return lf_session_error(LFHostSessionErrorContentAllocation,
                            @"The selected content could not be allocated.",
                            nil, underlyingError);
  }
  LFHostSessionErrorCode code = LFHostSessionErrorReader;
  if (experimentalNES) {
    switch (underlyingError.code) {
      case LFContentReaderErrorTooLarge:
        code = LFHostSessionErrorContentTooLarge;
        break;
      case LFContentReaderErrorExtent:
        code = LFHostSessionErrorContentExtent;
        break;
      case LFContentReaderErrorChanged:
        code = LFHostSessionErrorContentChanged;
        break;
    }
  }
  return lf_session_error(code,
                          @"The selected content is invalid or unavailable.",
                          nil, underlyingError);
}

#if defined(LF_HOST_COLECOLOCO)
NSData *LFHostReadColecoVisionFirmwareAtPath(NSString *path,
                                             NSError **error) {
  if (error != NULL) {
    *error = nil;
  }
  if (path.length == 0U) {
    if (error != NULL) {
      *error = lf_session_error(
          LFHostSessionErrorColecoFirmwareMissing,
          @"ColecoVision firmware has not been selected.", nil, nil);
    }
    return nil;
  }
  LFContentReader *reader = [[LFContentReader alloc] init];
  NSError *readerError = nil;
  NSData *bytes = [reader readAtPath:path
                        maximumBytes:LF_COLECO_FIRMWARE_BYTES
                               error:&readerError];
  if (bytes == nil) {
    if (error != NULL) {
      *error = readerError.code == LFContentReaderErrorTooLarge
          ? lf_session_error(
                LFHostSessionErrorColecoFirmwareExtent,
                @"ColecoVision firmware must be exactly 8 KiB.", nil,
                readerError)
          : lf_session_content_read_error(readerError, NO);
    }
    return nil;
  }
  if (bytes.length != LF_COLECO_FIRMWARE_BYTES) {
    if (error != NULL) {
      *error = lf_session_error(
          LFHostSessionErrorColecoFirmwareExtent,
          @"ColecoVision firmware must be exactly 8 KiB.", nil, nil);
    }
    return nil;
  }
  return [bytes copy];
}

NSData *LFHostBuildColecoVisionBundle(NSData *firmwareBytes,
                                      NSData *cartridgeBytes,
                                      NSError **error) {
  if (error != NULL) {
    *error = nil;
  }
  if (firmwareBytes == nil ||
      firmwareBytes.length != LF_COLECO_FIRMWARE_BYTES) {
    if (error != NULL) {
      const LFHostSessionErrorCode code = firmwareBytes == nil
          ? LFHostSessionErrorColecoFirmwareMissing
          : LFHostSessionErrorColecoFirmwareExtent;
      *error = lf_session_error(
          code, code == LFHostSessionErrorColecoFirmwareMissing
                    ? @"ColecoVision firmware has not been selected."
                    : @"ColecoVision firmware must be exactly 8 KiB.",
          nil, nil);
    }
    return nil;
  }
  if (cartridgeBytes == nil ||
      !lf_coleco_cart_size_supported(cartridgeBytes.length)) {
    if (error != NULL) {
      *error = lf_session_error(
          LFHostSessionErrorColecoCartridgeExtent,
          @"The selected ColecoVision cartridge has an unsupported size.",
          nil, nil);
    }
    return nil;
  }
  const NSUInteger totalBytes = LF_COLECO_BUNDLE_HEADER_BYTES +
      firmwareBytes.length + cartridgeBytes.length;
  NSMutableData *bundle = [NSMutableData dataWithLength:totalBytes];
  if (bundle == nil) {
    if (error != NULL) {
      *error = lf_session_error(
          LFHostSessionErrorContentAllocation,
          @"The ColecoVision content could not be prepared.", nil, nil);
    }
    return nil;
  }
  uint8_t *bytes = bundle.mutableBytes;
  memcpy(bytes, "CVB1", 4U);
  const uint32_t firmwareLength = (uint32_t)firmwareBytes.length;
  const uint32_t cartridgeLength = (uint32_t)cartridgeBytes.length;
  for (size_t index = 0U; index < 4U; ++index) {
    bytes[4U + index] = (uint8_t)(firmwareLength >> (index * 8U));
    bytes[8U + index] = (uint8_t)(cartridgeLength >> (index * 8U));
  }
  memcpy(bytes + LF_COLECO_BUNDLE_HEADER_BYTES,
         firmwareBytes.bytes, firmwareBytes.length);
  memcpy(bytes + LF_COLECO_BUNDLE_HEADER_BYTES + firmwareBytes.length,
         cartridgeBytes.bytes, cartridgeBytes.length);
  return [bundle copy];
}

BOOL LFHostColecoVisionBundleIsValid(NSData *bundleBytes) {
  if (bundleBytes == nil ||
      bundleBytes.length < LF_COLECO_BUNDLE_HEADER_BYTES ||
      bundleBytes.length > LF_COLECO_MAX_CONTENT_BYTES) {
    return NO;
  }
  const uint8_t *bytes = bundleBytes.bytes;
  if (memcmp(bytes, "CVB1", 4U) != 0) {
    return NO;
  }
  const uint32_t firmwareLength = (uint32_t)bytes[4U] |
      ((uint32_t)bytes[5U] << 8U) | ((uint32_t)bytes[6U] << 16U) |
      ((uint32_t)bytes[7U] << 24U);
  const uint32_t cartridgeLength = (uint32_t)bytes[8U] |
      ((uint32_t)bytes[9U] << 8U) | ((uint32_t)bytes[10U] << 16U) |
      ((uint32_t)bytes[11U] << 24U);
  return firmwareLength == LF_COLECO_FIRMWARE_BYTES &&
      lf_coleco_cart_size_supported(cartridgeLength) &&
      bundleBytes.length == LF_COLECO_BUNDLE_HEADER_BYTES +
          (NSUInteger)firmwareLength + (NSUInteger)cartridgeLength;
}
#endif

typedef NS_ENUM(NSUInteger, LFHostAdvanceOutcome) {
  LFHostAdvanceRejected,
  LFHostAdvanceContinued,
  LFHostAdvanceHalted,
};

static NSError *lf_session_advance_end_error(LFHostAdvanceOutcome outcome,
                                             NSString *failureDescription) {
  if (outcome == LFHostAdvanceHalted) {
    return lf_session_error(LFHostSessionErrorPlaybackStopped,
                            @"The console stopped running this game.",
                            nil, nil);
  }
  return lf_session_error(LFHostSessionErrorAdvance, failureDescription,
                          nil, nil);
}

static uint64_t lf_monotonic_nanoseconds(void) {
  struct timespec now = {0, 0};
  if (clock_gettime(CLOCK_MONOTONIC, &now) != 0 || now.tv_sec < 0 ||
      now.tv_nsec < 0) {
    return 0U;
  }
  return (uint64_t)now.tv_sec * UINT64_C(1000000000) + (uint64_t)now.tv_nsec;
}

static NSString *lf_session_sha256(NSData *bytes) {
  unsigned char digest[CC_SHA256_DIGEST_LENGTH] = {0};
  if (bytes == nil ||
      CC_SHA256(bytes.bytes, (CC_LONG)bytes.length, digest) == NULL) {
    return nil;
  }
  NSMutableString *hex = [NSMutableString stringWithCapacity:64U];
  for (NSUInteger index = 0U; index < sizeof(digest); ++index) {
    [hex appendFormat:@"%02x", digest[index]];
  }
  return [hex copy];
}

static NSUInteger lf_battery_save_extent_for_profile(
    LFHostProfileKind kind, NSString *profileID, NSString *configurationID) {
  if (kind == LFHostProfileKindDMG &&
      [profileID isEqualToString:@"gabbaboy-dmg-v1"] &&
      [configurationID isEqualToString:@"gabbaboy-dmg-default"]) {
    return LFHostBatterySaveDMGExtent;
  }
  if (kind == LFHostProfileKindSMS &&
      [profileID isEqualToString:@"cogmaster-sms-ntsc-v1"] &&
      [configurationID isEqualToString:@"sms2-export-ntsc-fm-off"]) {
    return 32768U;
  }
  if (kind == LFHostProfileKindGameGear &&
      [profileID isEqualToString:@"cogmaster-gg-ntsc-v1"] &&
      [configurationID isEqualToString:@"gg-export-ntsc-native-fm-off"]) {
    return 128U;
  }
  if (kind == LFHostProfileKindGenesis &&
      [profileID isEqualToString:@"genewhip-ntsc-v1"] &&
      [configurationID isEqualToString:@"genewhip-va3-ntsc-u-sram8k"]) {
    return 8192U;
  }
  return 0U;
}

static BOOL lf_deadline(uint64_t origin, uint64_t index,
                        uint32_t rateNumerator, uint32_t rateDenominator,
                        uint64_t *deadline) {
  if (rateNumerator == 0U || rateDenominator == 0U || deadline == NULL) {
    return NO;
  }
  const __uint128_t scaled = (__uint128_t)index * rateDenominator *
                              UINT64_C(1000000000);
  const __uint128_t offset =
      (scaled + rateNumerator - 1U) / rateNumerator;
  if (offset > UINT64_MAX || offset + origin > UINT64_MAX) {
    return NO;
  }
  *deadline = origin + (uint64_t)offset;
  return YES;
}

static uint32_t lf_host_rate_numerator(LFHostProfileKind kind,
                                       const lf_profile *profile) {
#if defined(LF_HOST_EXPERIMENTAL_NES)
  if (kind == LFHostProfileKindNES) {
    return LFHostNESPresentationRate;
  }
#else
  (void)kind;
#endif
  return profile->frame_rate_numerator;
}

static uint32_t lf_host_rate_denominator(LFHostProfileKind kind,
                                         const lf_profile *profile) {
#if defined(LF_HOST_EXPERIMENTAL_NES)
  if (kind == LFHostProfileKindNES) {
    return 1U;
  }
#else
  (void)kind;
#endif
  return profile->frame_rate_denominator;
}

static BOOL lf_path_has_suffix(NSString *path, NSString *suffix) {
  return [path.pathExtension caseInsensitiveCompare:suffix] ==
         NSOrderedSame;
}

#if defined(LF_HOST_CORE_WAVE)
typedef struct LFHostCoreWaveProfileContract {
  LFHostProfileKind kind;
  const char *profileID;
  const char *coreID;
  const char *configurationID;
  uint32_t inputMask;
  uint32_t maxWorkUnits;
  lf_video_format videoFormat;
  uint32_t videoWidth;
  uint32_t videoHeight;
  uint32_t videoBytesPerPixel;
  uint32_t audioRateNumerator;
  uint32_t audioRateDenominator;
  uint32_t audioChannels;
  lf_audio_encoding audioEncoding;
  lf_audio_layout audioLayout;
  uint32_t maxAudioSamples;
  uint32_t frameRateNumerator;
  uint32_t frameRateDenominator;
  size_t maxContentBytes;
} LFHostCoreWaveProfileContract;

static const LFHostCoreWaveProfileContract kLFHostCoreWaveContracts[] = {
    {LFHostProfileKindSMS, "cogmaster-sms-ntsc-v1", "cogmaster",
     "sms2-export-ntsc-fm-off", UINT32_C(0x0003F3F3), 1U, LF_VIDEO_RGB24,
     256U, 192U, 3U, 48000U, 1U, 1U, LF_AUDIO_S16_NATIVE,
     LF_AUDIO_INTERLEAVED, 802U, 1640625U, 27379U, (size_t)1049088U},
    {LFHostProfileKindGameGear, "cogmaster-gg-ntsc-v1", "cogmaster",
     "gg-export-ntsc-native-fm-off", UINT32_C(0x000200F3), 1U,
     LF_VIDEO_RGB24, 160U, 144U, 3U, 48000U, 1U, 2U,
     LF_AUDIO_S16_NATIVE, LF_AUDIO_INTERLEAVED, 1604U, 1640625U, 27379U,
     (size_t)1049088U},
    {LFHostProfileKindGenesis, "genewhip-ntsc-v1", "genewhip",
     "genewhip-va3-ntsc-u-linear", UINT32_C(0x0000FFFF), 4U,
     LF_VIDEO_RGB24, 320U, 224U, 3U, 48000U, 1U, 2U,
     LF_AUDIO_S16_NATIVE, LF_AUDIO_INTERLEAVED, 65536U, 53693175U, 896040U,
     (size_t)4194304U},
#if defined(LF_HOST_TWENTYSIXHUNDO)
    {LFHostProfileKindAtari2600, LF_TWENTYSIXHUNDO_PROFILE_ID, "twentysixhundo",
     LF_TWENTYSIXHUNDO_CONFIGURATION_ID, LF_TWENTYSIXHUNDO_INPUT_MASK, 1U,
     LF_VIDEO_RGB24, 160U, 192U, 3U, 48000U, 1U, 1U,
     LF_AUDIO_S16_NATIVE, LF_AUDIO_INTERLEAVED, 802U, 3579545U, 59736U,
     (size_t)8192U},
#endif
#if defined(LF_HOST_COLECOLOCO)
    {LFHostProfileKindColecoVision, LF_COLECO_PROFILE_ID, "colecoloco",
     LF_COLECO_CONFIGURATION_ID, UINT32_C(0x000000F3), 1U,
     LF_VIDEO_RGB24, 256U, 192U, 3U, 48000U, 1U, 1U,
     LF_AUDIO_S16_NATIVE, LF_AUDIO_INTERLEAVED, 802U, 3579545U, 59736U,
     (size_t)LF_COLECO_MAX_CONTENT_BYTES},
#endif
};

static const LFHostCoreWaveProfileContract *
lf_host_core_wave_contract(LFHostProfileKind kind) {
  for (size_t index = 0U;
       index < sizeof(kLFHostCoreWaveContracts) /
                   sizeof(kLFHostCoreWaveContracts[0]);
       ++index) {
    if (kLFHostCoreWaveContracts[index].kind == kind) {
      return &kLFHostCoreWaveContracts[index];
    }
  }
  return NULL;
}

#endif

static BOOL lf_is_known_a78(NSData *content) {
  return content.length >= 128U &&
         memcmp((const uint8_t *)content.bytes + 1U, "ATARI7800", 9U) == 0;
}

static BOOL lf_is_valid_dmg(NSData *content, BOOL *cgbOnly) {
  const uint8_t *bytes = (const uint8_t *)content.bytes;
  const size_t size = content.length;
  if (size < 0x150U) {
    return NO;
  }
  uint8_t checksum = 0U;
  for (size_t index = 0x134U; index <= 0x14CU; ++index) {
    checksum = (uint8_t)(checksum - bytes[index] - 1U);
  }
  if (checksum != bytes[0x14DU]) {
    return NO;
  }
  size_t declaredBytes = 0U;
  const uint8_t romSizeCode = bytes[0x148U];
  if (romSizeCode <= 8U) {
    declaredBytes = (size_t)32768U << romSizeCode;
  } else if (romSizeCode == 0x52U) {
    declaredBytes = (size_t)72U * 16384U;
  } else if (romSizeCode == 0x53U) {
    declaredBytes = (size_t)80U * 16384U;
  } else if (romSizeCode == 0x54U) {
    declaredBytes = (size_t)96U * 16384U;
  }
  if (declaredBytes != size) {
    return NO;
  }
  const uint8_t cgbFlag = bytes[0x143U];
  if (cgbFlag == 0xC0U) {
    if (cgbOnly != NULL) {
      *cgbOnly = YES;
    }
    return YES;
  }
  return cgbFlag == 0x00U || cgbFlag == 0x80U;
}

#if defined(LF_HOST_CORE_WAVE)
static BOOL lf_is_bounded_z80_image(NSData *content) {
  const size_t size = content.length;
  const BOOL plainROM = size >= 8192U && size <= (size_t)1049088U &&
      (size % 8192U == 0U || size % 8192U == 512U);
  return plainROM && !lf_is_known_a78(content) &&
         !lf_is_valid_dmg(content, NULL);
}

static uint32_t lf_read_be32(const uint8_t *bytes) {
  return ((uint32_t)bytes[0] << 24U) | ((uint32_t)bytes[1] << 16U) |
         ((uint32_t)bytes[2] << 8U) | (uint32_t)bytes[3];
}

static BOOL lf_is_bounded_68000_image(NSData *content) {
  const uint8_t *bytes = (const uint8_t *)content.bytes;
  const size_t size = content.length;
  if (size < 512U || size > (size_t)4194304U || (size & 1U) != 0U ||
      lf_is_known_a78(content) || lf_is_valid_dmg(content, NULL) ||
      (size >= 4U && memcmp(bytes, "NES\x1a", 4U) == 0)) {
    return NO;
  }
  const uint32_t initialStack = lf_read_be32(bytes);
  const uint32_t initialPC = lf_read_be32(bytes + 4U);
  return initialStack >= UINT32_C(0x00001000) &&
         initialStack <= UINT32_C(0x00FFFFFF) && (initialStack & 1U) == 0U &&
         initialPC >= UINT32_C(0x00000200) && (initialPC & 1U) == 0U &&
         (uint64_t)initialPC < (uint64_t)size;
}

static size_t lf_selected_content_limit(NSString *path) {
#if defined(LF_HOST_TWENTYSIXHUNDO)
  if (lf_path_has_suffix(path, @"a26")) {
    return 8192U;
  }
#endif
#if defined(LF_HOST_COLECOLOCO)
  if (lf_path_has_suffix(path, @"col")) {
    return (size_t)LF_COLECO_MAX_CONTENT_BYTES;
  }
#endif
  if (lf_path_has_suffix(path, @"md") ||
      lf_path_has_suffix(path, @"gen") ||
      lf_path_has_suffix(path, @"bin")) {
    return (size_t)4194304U;
  }
  if (lf_path_has_suffix(path, @"sms") || lf_path_has_suffix(path, @"gg")) {
    return (size_t)1049088U;
  }
  return (size_t)1048704U;
}
#endif

static LFHostProfileKind lf_profile_kind_for_content(NSData *content,
                                                      NSString *path,
                                                      BOOL *cgbOnly) {
  if (cgbOnly != NULL) {
    *cgbOnly = NO;
  }
  const BOOL nesExtension =
      [path.pathExtension caseInsensitiveCompare:@"nes"] == NSOrderedSame;
  if (nesExtension) {
#if defined(LF_HOST_EXPERIMENTAL_NES)
    const uint8_t *bytes = (const uint8_t *)content.bytes;
    const size_t size = content.length;
    return size >= 4U && memcmp(bytes, "NES\x1a", 4U) == 0
               ? LFHostProfileKindNES
               : LFHostProfileKindUnknown;
#else
    return LFHostProfileKindUnknown;
#endif
  }
  if (lf_path_has_suffix(path, @"a26")) {
#if defined(LF_HOST_TWENTYSIXHUNDO)
    return content.length == 8192U ? LFHostProfileKindAtari2600
                                    : LFHostProfileKindUnknown;
#else
    return LFHostProfileKindUnknown;
#endif
  }
  if (lf_path_has_suffix(path, @"col")) {
#if defined(LF_HOST_COLECOLOCO)
    return LFHostColecoVisionBundleIsValid(content)
               ? LFHostProfileKindColecoVision
               : LFHostProfileKindUnknown;
#else
    return LFHostProfileKindUnknown;
#endif
  }
  /* The new suffixes bind a single candidate. Structural checks reject empty,
     wrong-family and malformed images before a core instance exists. The
     native loader remains the final authority for each selected cartridge. */
  if (lf_path_has_suffix(path, @"sms")) {
#if defined(LF_HOST_CORE_WAVE)
    return lf_is_bounded_z80_image(content) ? LFHostProfileKindSMS
                                            : LFHostProfileKindUnknown;
#else
    return LFHostProfileKindUnknown;
#endif
  }
  if (lf_path_has_suffix(path, @"gg")) {
#if defined(LF_HOST_CORE_WAVE)
    return lf_is_bounded_z80_image(content) ? LFHostProfileKindGameGear
                                            : LFHostProfileKindUnknown;
#else
    return LFHostProfileKindUnknown;
#endif
  }
  if (lf_path_has_suffix(path, @"md") || lf_path_has_suffix(path, @"gen") ||
      lf_path_has_suffix(path, @"bin")) {
#if defined(LF_HOST_CORE_WAVE)
    return lf_is_bounded_68000_image(content) ? LFHostProfileKindGenesis
                                               : LFHostProfileKindUnknown;
#else
    return LFHostProfileKindUnknown;
#endif
  }
  if (lf_is_known_a78(content)) {
    return LFHostProfileKindA78;
  }
  if (lf_is_valid_dmg(content, cgbOnly)) {
    return LFHostProfileKindDMG;
  }
  return LFHostProfileKindUnknown;
}


#if defined(LF_HOST_DIAGNOSTICS)
/* Formats the session's opened profile identity from its real fields. Nil
   components are omitted so a profile with a partial identity still yields a
   bounded string instead of a placeholder. Never invents core or version
   values: every component comes from the lf_profile the core reported. */
static NSString *lf_host_diagnostics_profile_identity(const lf_profile *profile) {
  if (profile == NULL) {
    return nil;
  }
  NSMutableArray<NSString *> *parts = [NSMutableArray arrayWithCapacity:3U];
  const char *fields[3] = {profile->profile_id, profile->core_id,
                           profile->build_id};
  for (NSUInteger index = 0U; index < 3U; ++index) {
    if (fields[index] == NULL) {
      continue;
    }
    NSString *value = [NSString stringWithUTF8String:fields[index]];
    if (value.length > 0U) {
      [parts addObject:value];
    }
  }
  return parts.count > 0U
             ? [parts componentsJoinedByString:@" · "]
             : nil;
}
#endif

@implementation LFHostSession {
  dispatch_queue_t _queue;
  dispatch_queue_t _callbackQueue;
#if defined(LF_HOST_SESSION_TESTING)
  LFHostClock _clock;
  LFHostSessionObserver _observer;
  LFHostOutputAllocator _outputAllocator;
  BOOL _replayEvidenceEnabled;
#endif
#if defined(LF_HOST_DIAGNOSTICS)
#if defined(LF_HOST_SESSION_TESTING)
  /* The dual installed-test build reuses the test observer block type so it
     need not add the production typedef to the test-only header. */
  LFHostSessionObserver _diagnosticsObserver;
#else
  LFHostDiagnosticsObserver _diagnosticsObserver;
#endif
#endif
  NSString *_retainedContentDigest;
#if defined(LF_HOST_DIAGNOSTICS)
  NSUInteger _retainedContentByteLength;
#endif
  LFAudioOutput *_audioOutput;
  LFHostAudioOutputFactory _audioOutputFactory;
  LFHostProfileKind _selectedProfileKind;
  BOOL _genesisSRAMForOpen;
  dispatch_source_t _timer;
  lf_instance *_instance;
  lf_profile _profile;
  uint8_t *_video;
  int16_t *_audio;
  size_t _videoBytes;
  size_t _videoStrideBytes;
  size_t _audioCapacity;
  uint64_t _generation;
  uint64_t _sequence;
  uint64_t _clockOrigin;
  uint64_t _nextDeadlineIndex;
  uint64_t _lastCumulativeCoreTicks;
  uint64_t _queuedResetPulseGeneration;
  uint64_t _consumedResetPulseGeneration;
  uint32_t _inputButtons;
  BOOL _consoleSelectPulsePending;
  BOOL _stopping;
  BOOL _stopQueued;
  BOOL _stopFinished;
  BOOL _callReserved;
  BOOL _timerStarted;
  BOOL _paused;
#if defined(LF_HOST_SESSION_TESTING)
  BOOL _manualTimerDelivery;
  BOOL _testAdvanceOneOverdueDeadline;
  uint64_t _testScheduledDeadline;
#endif
  BOOL _opening;
  BOOL _opened;
  BOOL _mainInvalidationPending;
  BOOL _audioMuted;
  BOOL _steadyUpdateFailureDelivered;
  LFHostSteadyUpdateFailureHandler _steadyUpdateFailureHandler;
  LFHostFrame *_latestFrame;
  NSMutableArray<LFHostStopCompletion> *_stopCompletions;
  LFContentReader *_contentReader;
  LFHostBatterySaveStore *_batterySaveStore;
  LFHostBatterySaveIdentity *_batterySaveIdentity;
  NSData *_batterySaveExpectedRecordVersion;
  LFHostBatterySaveOutcomeHandler _batterySaveOutcomeHandler;
  NSURL *_batterySaveRootURLForTesting;
  BOOL _batterySavePersistenceEnabled;
  BOOL _batterySaveOutcomeDelivered;
#if defined(LF_HOST_SESSION_TESTING)
  LFHostSessionProfileMutation _testingProfileMutation;
  LFHostSessionResultMutation _testingResultMutation;
  LFHostSessionRequestMutation _testingRequestMutation;
  LFHostSessionVideoMutation _testingVideoMutation;
  lf_status _testingLastInputStatus;
  lf_status _testingLastAdvanceStatus;
  lf_run_result _testingLastRunResult;
  uint32_t _testingLastSampledButtons;
  BOOL _testingConfigurationSet;
#endif
}

- (instancetype)initWithFrameHandler:(LFHostFrameHandler)frameHandler {
#if defined(LF_HOST_SESSION_TESTING)
  return [self initWithFrameHandler:frameHandler
                      callbackQueue:dispatch_get_main_queue()
                              clock:nil
                           observer:nil];
#else
  return [self initWithFrameHandler:frameHandler
                      callbackQueue:dispatch_get_main_queue()
                        audioOutput:nil];
#endif
}

- (instancetype)initWithFrameHandler:(LFHostFrameHandler)frameHandler
                       callbackQueue:(dispatch_queue_t)callbackQueue
                         audioOutput:(LFAudioOutput *)audioOutput {
  self = [super init];
  if (self != nil) {
    static uint64_t nextGeneration = 0U;
    @synchronized([LFHostSession class]) {
      _generation = ++nextGeneration;
    }
    _queue = dispatch_queue_create("org.libfuturo.host.guest", DISPATCH_QUEUE_SERIAL);
    _callbackQueue = callbackQueue != nil ? callbackQueue
                                         : dispatch_get_main_queue();
    _audioOutput = audioOutput;
    _frameHandler = [frameHandler copy];
    _stopCompletions = [NSMutableArray array];
    _contentReader = [[LFContentReader alloc] init];
  }
  return self;
}

#if defined(LF_HOST_SESSION_TESTING)
- (instancetype)initWithFrameHandler:(LFHostFrameHandler)frameHandler
                       callbackQueue:(dispatch_queue_t)callbackQueue
                               clock:(LFHostClock)clock
                            observer:(LFHostSessionObserver)observer {
  return [self initWithFrameHandler:frameHandler
                      callbackQueue:callbackQueue
                              clock:clock
                           observer:observer
                    outputAllocator:nil];
}

- (instancetype)initWithFrameHandler:(LFHostFrameHandler)frameHandler
                       callbackQueue:(dispatch_queue_t)callbackQueue
                               clock:(LFHostClock)clock
                            observer:(LFHostSessionObserver)observer
                     outputAllocator:(LFHostOutputAllocator)outputAllocator {
  return [self initWithFrameHandler:frameHandler
                      callbackQueue:callbackQueue
                              clock:clock
                           observer:observer
                    outputAllocator:outputAllocator
                        audioOutput:nil];
}

- (instancetype)initWithFrameHandler:(LFHostFrameHandler)frameHandler
                       callbackQueue:(dispatch_queue_t)callbackQueue
                               clock:(LFHostClock)clock
                            observer:(LFHostSessionObserver)observer
                     outputAllocator:(LFHostOutputAllocator)outputAllocator
                         audioOutput:(LFAudioOutput *)audioOutput {
  self = [self initWithFrameHandler:frameHandler
                      callbackQueue:callbackQueue
                        audioOutput:audioOutput];
  if (self != nil) {
    if (clock != nil) {
      _clock = [clock copy];
    } else {
      _clock = ^uint64_t{ return lf_monotonic_nanoseconds(); };
    }
    _observer = [observer copy];
    if (outputAllocator != nil) {
      _outputAllocator = [outputAllocator copy];
    } else {
      _outputAllocator = ^void *(size_t count, size_t size) {
        return calloc(count, size);
      };
    }
  }
  return self;
}
#endif

- (NSString *)captureProfileToken {
  lf_profile profile = {0};
  LFHostProfileKind kind = LFHostProfileKindUnknown;
  @synchronized(self) {
    profile = _profile;
    kind = _selectedProfileKind;
  }
  NSString *profileID = nil;
  if (profile.profile_id != NULL) {
    profileID = [NSString stringWithUTF8String:profile.profile_id];
  }
  if (profileID.length > 0U) {
    return LFHostCaptureSanitizedProfileToken(profileID);
  }
  return LFHostCaptureTokenForProfileKind(kind);
}

- (uint32_t)presentationRateNumerator {
  lf_profile profile = {0};
  LFHostProfileKind kind = LFHostProfileKindUnknown;
  @synchronized(self) {
    profile = _profile;
    kind = _selectedProfileKind;
  }
  return lf_host_rate_numerator(kind, &profile);
}

- (uint32_t)presentationRateDenominator {
  lf_profile profile = {0};
  LFHostProfileKind kind = LFHostProfileKindUnknown;
  @synchronized(self) {
    profile = _profile;
    kind = _selectedProfileKind;
  }
  return lf_host_rate_denominator(kind, &profile);
}

- (NSString *)contentDigest {
  @synchronized(self) {
    return _retainedContentDigest;
  }
}

#if defined(LF_HOST_DIAGNOSTICS)
- (NSUInteger)contentByteLength {
  @synchronized(self) {
    return _retainedContentByteLength;
  }
}

- (NSString *)diagnosticsProfileIdentity {
  lf_profile profile = {0};
  @synchronized(self) {
    profile = _profile;
  }
  return lf_host_diagnostics_profile_identity(&profile);
}

- (NSString *)attemptedProfileIdentity {
  lf_profile profile = {0};
  LFHostProfileKind kind = LFHostProfileKindUnknown;
  @synchronized(self) {
    profile = _profile;
    kind = _selectedProfileKind;
  }
  NSString *identity = lf_host_diagnostics_profile_identity(&profile);
  if (identity.length > 0U) {
    return identity;
  }
  switch (kind) {
    case LFHostProfileKindNES:
      return @"nesturbator-ntsc-v1";
    case LFHostProfileKindDMG:
      return @"gabbaboy-dmg-v1";
    case LFHostProfileKindPAL:
      return @"muhtari-pal-v1";
    case LFHostProfileKindA78:
      return @"muhtari-ntsc-v1";
    case LFHostProfileKindSMS:
      return @"cogmaster-sms-ntsc-v1";
    case LFHostProfileKindGameGear:
      return @"cogmaster-gg-ntsc-v1";
    case LFHostProfileKindGenesis:
      return @"genewhip-ntsc-v1";
#if defined(LF_HOST_TWENTYSIXHUNDO)
    case LFHostProfileKindAtari2600:
      return @LF_TWENTYSIXHUNDO_PROFILE_ID;
#endif
    default:
      return @"auto";
  }
}

#if defined(LF_HOST_SESSION_TESTING)
- (NSString *)diagnosticsProfileIdentityForProfileForTesting:
    (const lf_profile *)profile {
  return lf_host_diagnostics_profile_identity(profile);
}
#endif

- (void)setDiagnosticsObserver:
#if defined(LF_HOST_SESSION_TESTING)
    (LFHostSessionObserver)observer {
#else
    (LFHostDiagnosticsObserver)observer {
#endif
  dispatch_sync(_queue, ^{
    @synchronized(self) {
      self->_diagnosticsObserver = [observer copy];
    }
  });
}
#endif

- (uint64_t)currentTime {
#if defined(LF_HOST_SESSION_TESTING)
  return _clock();
#else
  return lf_monotonic_nanoseconds();
#endif
}

- (void *)allocateOutputCount:(size_t)count size:(size_t)size {
#if defined(LF_HOST_SESSION_TESTING)
  return _outputAllocator(count, size);
#else
  return calloc(count, size);
#endif
}

#if defined(LF_HOST_SESSION_TESTING)
- (BOOL)configureTestingBeforeOpenWithProfileMutation:
            (LFHostSessionProfileMutation)profileMutation
    resultMutation:(LFHostSessionResultMutation)resultMutation
      contentReader:(LFContentReader *)contentReader {
  @synchronized(self) {
    if (_stopping || _opening || _opened || _testingConfigurationSet) {
      return NO;
    }
    _testingConfigurationSet = YES;
    _testingProfileMutation = [profileMutation copy];
    _testingResultMutation = [resultMutation copy];
    if (contentReader != nil) {
      _contentReader = contentReader;
    }
    return YES;
  }
}

- (BOOL)setBatterySaveRootURLForTesting:(NSURL *)rootURL {
  if (rootURL == nil || !rootURL.isFileURL || rootURL.path.length == 0U) {
    return NO;
  }
  @synchronized(self) {
    if (_opening || _opened || _stopping || _instance != NULL) {
      return NO;
    }
    _batterySaveRootURLForTesting = [rootURL URLByStandardizingPath];
  }
  return YES;
}

- (void)copyBatteryMediaForTestingWithCompletion:
    (LFHostSessionBatteryMediaCompletion)completion {
  if (completion == nil) {
    return;
  }
  dispatch_async(_queue, ^{
    NSMutableData *payload = nil;
    NSString *mediaIdentity = nil;
    NSUInteger mediaExtent = 0U;
    NSString *profileID = self->_profile.profile_id != NULL
        ? [NSString stringWithUTF8String:self->_profile.profile_id]
        : nil;
    NSString *configurationID =
        self->_profile.effective_configuration_id != NULL
            ? [NSString stringWithUTF8String:
                           self->_profile.effective_configuration_id]
            : nil;
    const NSUInteger expectedExtent = lf_battery_save_extent_for_profile(
        self->_selectedProfileKind, profileID, configurationID);
    if (self->_instance != NULL && expectedExtent > 0U &&
        [self reserveCoreCall]) {
      NSMutableData *candidate = [NSMutableData dataWithLength:expectedExtent];
      lf_media_info mediaInfo = {.struct_size = sizeof(mediaInfo)};
      const lf_status status = lf_copy_media(
          self->_instance, candidate.mutableBytes, candidate.length, &mediaInfo);
      [self releaseCoreCall];
      if (status == LF_OK && mediaInfo.identity != NULL &&
          mediaInfo.struct_size == sizeof(mediaInfo) &&
          mediaInfo.extent_bytes == expectedExtent) {
        payload = candidate;
        mediaIdentity = [NSString stringWithUTF8String:mediaInfo.identity];
        mediaExtent = mediaInfo.extent_bytes;
      }
    }
    dispatch_async(self->_callbackQueue, ^{
      completion(payload, mediaIdentity, mediaExtent);
    });
  });
}

- (BOOL)armResultMutationForTesting:
    (LFHostSessionResultMutation)resultMutation {
  @synchronized(self) {
    if (resultMutation == nil || !_opened || _opening || _stopping ||
        _stopQueued || _stopFinished || _timerStarted ||
        _testingResultMutation != nil) {
      return NO;
    }
    _testingResultMutation = [resultMutation copy];
    return YES;
  }
}

- (BOOL)armRequestMutationForTesting:
    (LFHostSessionRequestMutation)requestMutation {
  @synchronized(self) {
    if (requestMutation == nil || !_opened || _opening || !_timerStarted ||
        _paused || _stopping || _stopQueued || _stopFinished ||
        !_manualTimerDelivery || _testingRequestMutation != nil) {
      return NO;
    }
    _testingRequestMutation = [requestMutation copy];
    return YES;
  }
}

- (BOOL)armVideoMutationForTesting:
    (LFHostSessionVideoMutation)videoMutation {
  @synchronized(self) {
    if (videoMutation == nil || !_opened || !_timerStarted ||
        !_manualTimerDelivery || _paused || _stopping || _stopQueued ||
        _stopFinished || _testingVideoMutation != nil) {
      return NO;
    }
    _testingVideoMutation = [videoMutation copy];
  }
  return YES;
}
#endif

- (BOOL)isStopping {
  @synchronized(self) {
    return _stopping;
  }
}

- (LFHostProfileKind)selectedProfileKind {
  @synchronized(self) {
    return _selectedProfileKind;
  }
}

- (NSString *)activeConfigurationID {
  @synchronized(self) {
    if (!_opened || _profile.effective_configuration_id == NULL) {
      return nil;
    }
    return [NSString stringWithUTF8String:
                _profile.effective_configuration_id];
  }
}

- (BOOL)isOpened {
  @synchronized(self) {
    return _opened;
  }
}

#if defined(LF_HOST_SESSION_TESTING) && defined(LF_HOST_EXPERIMENTAL_NES)
- (BOOL)verifyExperimentalNESCadenceForTesting {
  lf_profile profile = {.struct_size = sizeof(profile)};
  if (lf_get_profile("nesturbator-ntsc-v1", NULL, &profile) != LF_OK ||
      profile.frame_rate_numerator != 0U ||
      profile.frame_rate_denominator != 0U) {
    return NO;
  }
  const uint32_t numerator =
      lf_host_rate_numerator(LFHostProfileKindNES, &profile);
  const uint32_t denominator =
      lf_host_rate_denominator(LFHostProfileKindNES, &profile);
  if (numerator != 60U || denominator != 1U) {
    return NO;
  }
  const uint64_t origin = UINT64_C(3000000000);
  uint64_t previous = origin;
  for (uint64_t index = 1U; index <= 120U; ++index) {
    uint64_t actual = 0U;
    const __uint128_t scaled = (__uint128_t)index * denominator *
                               UINT64_C(1000000000);
    const uint64_t offset = (uint64_t)((scaled + numerator - 1U) / numerator);
    const uint64_t expected = origin + offset;
    if (!lf_deadline(origin, index, numerator, denominator, &actual) ||
        actual != expected ||
        (actual - previous != UINT64_C(16666666) &&
         actual - previous != UINT64_C(16666667))) {
      return NO;
    }
    previous = actual;
  }
  const uint64_t longIndex = UINT64_C(1000000000);
  const __uint128_t longScaled = (__uint128_t)longIndex * denominator *
                                 UINT64_C(1000000000);
  const uint64_t longExpected = origin +
      (uint64_t)((longScaled + numerator - 1U) / numerator);
  uint64_t longActual = 0U;
  uint64_t overflowDeadline = 0U;
  return lf_deadline(origin, longIndex, numerator, denominator, &longActual) &&
      longActual == longExpected &&
      !lf_deadline(UINT64_MAX - 1U, 1U, numerator, denominator,
                   &overflowDeadline);
}
#endif

- (BOOL)reserveCoreCall {
  @synchronized(self) {
    if (_stopping || _callReserved) {
      return NO;
    }
    _callReserved = YES;
    return YES;
  }
}

- (BOOL)canQueueConsoleSelectPulse {
  @synchronized(self) {
    return _opened && _timerStarted && !_paused && !_stopping &&
           !_stopQueued && !_stopFinished &&
           (_profile.input_mask &
            LF_MUHTARI_NTSC_V1_INPUT_CONSOLE_SELECT) != 0U;
  }
}

- (void)releaseCoreCall {
  @synchronized(self) {
    _callReserved = NO;
  }
}

- (void)deliverOpenCompletion:(LFHostCompletion)completion
                      success:(BOOL)success
                        error:(NSError *)error {
  if (completion == nil) {
    return;
  }
  dispatch_async(_callbackQueue, ^{
    completion(success, error);
  });
}

- (BOOL)profileIsSupported:(NSString **)message {
#if defined(LF_HOST_EXPERIMENTAL_NES)
  if (_selectedProfileKind == LFHostProfileKindNES) {
    const BOOL supported =
        _profile.profile_id != NULL &&
        strcmp(_profile.profile_id, "nesturbator-ntsc-v1") == 0 &&
        _profile.core_id != NULL && strcmp(_profile.core_id, "nesturbator") == 0 &&
        _profile.build_id != NULL &&
        strcmp(_profile.build_id,
               "nesturbator-4053e59bc654997383844dc7b9de39436123d7bb") == 0 &&
        _profile.effective_configuration_id != NULL &&
        strcmp(_profile.effective_configuration_id, "nesturbator-default") == 0 &&
        _profile.api_revision == 1U && _profile.behavior_revision == 26U &&
        _profile.input_mask == UINT32_C(0x0000FFFF) &&
        _profile.max_work_units == 1U && _profile.max_guest_units == UINT32_MAX &&
        _profile.atomic_quantum_units == 1U &&
        _profile.max_overshoot_units == 0U &&
        _profile.time_unit == LF_TIME_FRAME &&
        _profile.input_sampling == LF_INPUT_AT_ADVANCE_START &&
        _profile.video_format == LF_VIDEO_RGB24 &&
        _profile.video_width == 256U && _profile.video_height == 240U &&
        _profile.video_bytes_per_pixel == 3U &&
        _profile.min_video_stride_bytes == 768U &&
        lf_host_profile_audio_is_supported(&_profile, 1U) &&
        _profile.audio_rate_numerator == 48000U &&
        _profile.audio_rate_denominator == 1U &&
        _profile.max_audio_samples_per_call == 799U &&
        _profile.media_extent_bytes == 0U &&
        _profile.max_content_bytes == (size_t)67108864U &&
        _profile.frame_rate_numerator == 0U &&
        _profile.frame_rate_denominator == 0U &&
        (_audioOutput == nil ||
         (_audioOutput.maximumSampleCount == 799U &&
          _audioOutput.channelCount == 1U));
    if (!supported) {
      *message = @"The installed Nesturbator profile does not match the experimental host contract.";
    }
    return supported;
  }
#endif
#if defined(LF_HOST_CORE_WAVE)
  const LFHostCoreWaveProfileContract *coreWaveContract =
      lf_host_core_wave_contract(_selectedProfileKind);
  if (coreWaveContract != NULL) {
    const BOOL genesisSRAM =
        _selectedProfileKind == LFHostProfileKindGenesis &&
        _genesisSRAMForOpen;
    const char *expectedConfigurationID =
        genesisSRAM ? "genewhip-va3-ntsc-u-sram8k"
                    : coreWaveContract->configurationID;
    const size_t expectedMediaExtent = genesisSRAM ? 8192U : 0U;
    const BOOL supported =
        _profile.profile_id != NULL &&
        strcmp(_profile.profile_id, coreWaveContract->profileID) == 0 &&
        _profile.core_id != NULL &&
        strcmp(_profile.core_id, coreWaveContract->coreID) == 0 &&
        _profile.effective_configuration_id != NULL &&
        strcmp(_profile.effective_configuration_id,
               expectedConfigurationID) == 0 &&
        _profile.api_revision == 1U && _profile.behavior_revision == 1U &&
        _profile.input_mask == coreWaveContract->inputMask &&
        _profile.max_work_units == coreWaveContract->maxWorkUnits &&
        _profile.max_guest_units == UINT32_MAX &&
        _profile.atomic_quantum_units == 1U &&
        _profile.max_overshoot_units == 0U &&
        _profile.time_unit == LF_TIME_FRAME &&
        _profile.input_sampling == LF_INPUT_AT_ADVANCE_START &&
        _profile.video_format == coreWaveContract->videoFormat &&
        _profile.video_width == coreWaveContract->videoWidth &&
        _profile.video_height == coreWaveContract->videoHeight &&
        _profile.video_bytes_per_pixel ==
            coreWaveContract->videoBytesPerPixel &&
        _profile.min_video_stride_bytes ==
            coreWaveContract->videoWidth *
                coreWaveContract->videoBytesPerPixel &&
        lf_host_profile_audio_is_supported(
            &_profile, coreWaveContract->audioChannels) &&
        _profile.audio_encoding == coreWaveContract->audioEncoding &&
        _profile.audio_layout == coreWaveContract->audioLayout &&
        _profile.audio_rate_numerator ==
            coreWaveContract->audioRateNumerator &&
        _profile.audio_rate_denominator ==
            coreWaveContract->audioRateDenominator &&
        _profile.audio_channels == coreWaveContract->audioChannels &&
        _profile.max_audio_samples_per_call ==
            coreWaveContract->maxAudioSamples &&
        _profile.media_extent_bytes == expectedMediaExtent &&
        _profile.max_content_bytes == coreWaveContract->maxContentBytes &&
        _profile.frame_rate_numerator ==
            coreWaveContract->frameRateNumerator &&
        _profile.frame_rate_denominator ==
            coreWaveContract->frameRateDenominator &&
        (_audioOutput == nil ||
         (_audioOutput.maximumSampleCount ==
              coreWaveContract->maxAudioSamples &&
          _audioOutput.channelCount == coreWaveContract->audioChannels));
    if (!supported) {
      *message =
          @"The installed core-wave profile does not match the host contract.";
    }
    return supported;
  }
#endif
#if defined(LF_HOST_DUAL_PROFILE)
  const BOOL isDMG = _selectedProfileKind == LFHostProfileKindDMG;
  const char *expectedProfileID =
      isDMG ? "gabbaboy-dmg-v1" : "muhtari-ntsc-v1";
  const char *expectedCoreID = isDMG ? "gabbaboy" : "muhtari";
  const char *expectedConfigurationID =
      isDMG ? "gabbaboy-dmg-default" : "muhtari-ntsc-joystick-default";
  const uint32_t expectedInputMask = isDMG ? UINT32_C(0x000000FF)
                                           : UINT32_C(0x0003F3F3);
  const uint32_t expectedHeight = isDMG ? 144U : 242U;
  const uint32_t expectedAudioCapacity = isDMG ? 1608U : 801U;
  const uint32_t expectedRateNumerator = isDMG ? 262144U : 39375000U;
  const uint32_t expectedRateDenominator = isDMG ? 4389U : 656711U;
  const uint32_t expectedAPIRevision = isDMG ? 1U : 7U;
  const uint32_t expectedBehaviorRevision = isDMG ? 4U : 6U;
  const uint32_t expectedWidth = isDMG ? 160U : 320U;
  const uint32_t expectedChannels = isDMG ? 2U : 1U;
  const size_t expectedContentBytes = isDMG ? 32768U : 1048704U;
#elif defined(LF_HOST_PROFILE_PAL)
  const char *expectedProfileID = "muhtari-pal-v1";
  const char *expectedCoreID = "muhtari";
  const char *expectedConfigurationID = "muhtari-pal-joystick-default";
  const uint32_t expectedInputMask = UINT32_C(0x0000F1F1);
  const uint32_t expectedHeight = 292U;
  const uint32_t expectedAudioCapacity = 962U;
  const uint32_t expectedRateNumerator = 3546894U;
  const uint32_t expectedRateDenominator = 71051U;
  const uint32_t expectedAPIRevision = 8U;
  const uint32_t expectedBehaviorRevision = 0U;
  const uint32_t expectedWidth = 320U;
  const uint32_t expectedChannels = 1U;
  const size_t expectedContentBytes = 1048704U;
#else
  const char *expectedProfileID = "muhtari-ntsc-v1";
  const char *expectedCoreID = "muhtari";
  const char *expectedConfigurationID = "muhtari-ntsc-joystick-default";
  const uint32_t expectedInputMask = UINT32_C(0x0003F3F3);
  const uint32_t expectedHeight = 242U;
  const uint32_t expectedAudioCapacity = 801U;
  const uint32_t expectedRateNumerator = 39375000U;
  const uint32_t expectedRateDenominator = 656711U;
  const uint32_t expectedAPIRevision = 7U;
  const uint32_t expectedBehaviorRevision = 6U;
  const uint32_t expectedWidth = 320U;
  const uint32_t expectedChannels = 1U;
  const size_t expectedContentBytes = 1048704U;
#endif
  if (_profile.profile_id == NULL ||
      strcmp(_profile.profile_id, expectedProfileID) != 0 ||
      _profile.core_id == NULL || strcmp(_profile.core_id, expectedCoreID) != 0 ||
      _profile.effective_configuration_id == NULL ||
      strcmp(_profile.effective_configuration_id, expectedConfigurationID) != 0 ||
      _profile.api_revision != expectedAPIRevision ||
      (expectedBehaviorRevision != 0U &&
       _profile.behavior_revision != expectedBehaviorRevision) ||
      _profile.input_mask != expectedInputMask ||
      _profile.max_work_units != 1U ||
      _profile.max_guest_units != UINT32_MAX ||
      _profile.atomic_quantum_units != 1U ||
      _profile.max_overshoot_units != 0U ||
      _profile.time_unit != LF_TIME_FRAME ||
      _profile.input_sampling != LF_INPUT_AT_ADVANCE_START ||
      _profile.video_format != LF_VIDEO_INDEX8 ||
      _profile.video_width != expectedWidth ||
      _profile.video_height != expectedHeight ||
      _profile.video_bytes_per_pixel != 1U ||
      _profile.min_video_stride_bytes != expectedWidth ||
      !lf_host_profile_audio_is_supported(&_profile, expectedChannels) ||
      _profile.max_audio_samples_per_call != expectedAudioCapacity ||
      _profile.max_content_bytes != expectedContentBytes ||
      _profile.frame_rate_numerator != expectedRateNumerator ||
      _profile.frame_rate_denominator != expectedRateDenominator ||
      (_audioOutput != nil &&
       (_audioOutput.maximumSampleCount != expectedAudioCapacity ||
        _audioOutput.channelCount != expectedChannels))) {
    *message = @"The installed profile does not match the host's supported format.";
    return NO;
  }
  return YES;
}

- (BOOL)configureAudioOutputFactoryBeforeOpen:
    (LFHostAudioOutputFactory)factory {
  @synchronized(self) {
    if (factory == nil || _stopping || _opening || _opened ||
        _audioOutputFactory != nil || _audioOutput != nil) {
      return NO;
    }
    _audioOutputFactory = [factory copy];
    return YES;
  }
}

- (void)setInputButtons:(uint32_t)buttons {
  BOOL received = NO;
  BOOL replayDelivery = NO;
  BOOL diagnosticsDelivery = NO;
  @synchronized(self) {
    if (!_stopping) {
      _inputButtons = buttons;
      received = YES;
#if defined(LF_HOST_SESSION_TESTING)
      replayDelivery = _replayEvidenceEnabled;
#endif
#if defined(LF_HOST_DIAGNOSTICS)
      diagnosticsDelivery = _diagnosticsObserver != nil;
#endif
    }
  }
  if (received && (replayDelivery || diagnosticsDelivery)) {
    LF_HOST_SESSION_OBSERVE(self, LFHostSessionEventInputReceived, nil, nil,
                            _audioCapacity, buttons);
  }
}

- (void)queueConsoleResetPulse {
  @synchronized(self) {
    if (!_stopping && _queuedResetPulseGeneration < UINT64_MAX) {
      ++_queuedResetPulseGeneration;
    }
  }
}

- (void)queueConsoleSelectPulse {
  @synchronized(self) {
    if (_opened && _timerStarted && !_paused && !_stopping &&
        !_stopQueued && !_stopFinished &&
        (_profile.input_mask &
         LF_MUHTARI_NTSC_V1_INPUT_CONSOLE_SELECT) != 0U) {
      _consoleSelectPulsePending = YES;
    }
  }
}

#if defined(LF_HOST_SESSION_TESTING)
- (BOOL)enableReplayEvidenceForTesting {
  @synchronized(self) {
    if (_instance != NULL || _opened || _stopping || _stopQueued) {
      return NO;
    }
    _replayEvidenceEnabled = YES;
    return YES;
  }
}
#endif

- (void)setAudioMuted:(BOOL)muted {
  dispatch_async(_queue, ^{
    @synchronized(self) {
      if (self->_stopping || self->_stopQueued || self->_stopFinished) {
        return;
      }
      self->_audioMuted = muted;
      [self->_audioOutput setMuted:muted];
    }
  });
}

- (LFHostAdvanceOutcome)advanceOneWithResult:(lf_run_result *)observedResult
                 inputStatus:(lf_status *)observedInputStatus
               advanceStatus:(lf_status *)observedAdvanceStatus
              sampledButtons:(uint32_t *)observedSampledButtons {
  if (_instance == NULL || ![self reserveCoreCall]) {
    return LFHostAdvanceRejected;
  }
  lf_run_request request = {
      .struct_size = sizeof(request),
      .work_units = 1U,
      .video_data = _video,
      .video_capacity_bytes = _videoBytes,
      .video_stride_bytes = _videoStrideBytes,
      .audio_data = _audio,
      .audio_capacity_samples = _audioCapacity,
  };
  lf_run_result result = {.struct_size = sizeof(result)};
  LF_HOST_SESSION_OBSERVE(self, LFHostSessionEventAdvanceStarted, nil, nil,
                          _audioCapacity, 0U);
  uint32_t latestButtons = 0U;
  uint64_t resetPulseGeneration = 0U;
  BOOL resetPulsePending = NO;
  BOOL selectPulsePending = NO;
  @synchronized(self) {
    latestButtons = _inputButtons & _profile.input_mask;
#if defined(LF_HOST_CORE_WAVE)
    /* Cogmaster reuses the host Select bit for SMS guest Pause and Game Gear
       guest Start. Preserve the key state for those profiles; the native Game
       > Select command remains limited to the original Atari route. */
    const BOOL selectBitIsGuestInput =
        _selectedProfileKind == LFHostProfileKindSMS ||
        _selectedProfileKind == LFHostProfileKindGameGear;
    if (!selectBitIsGuestInput) {
      latestButtons &= ~LF_MUHTARI_NTSC_V1_INPUT_CONSOLE_SELECT;
    }
#else
    latestButtons &= ~LF_MUHTARI_NTSC_V1_INPUT_CONSOLE_SELECT;
#endif
    resetPulseGeneration = _queuedResetPulseGeneration;
    resetPulsePending =
        resetPulseGeneration != _consumedResetPulseGeneration &&
        (_profile.input_mask & LF_MUHTARI_NTSC_V1_INPUT_CONSOLE_RESET) != 0U;
    if (resetPulsePending) {
      latestButtons |= LF_MUHTARI_NTSC_V1_INPUT_CONSOLE_RESET;
    }
    selectPulsePending = _consoleSelectPulsePending &&
        (_profile.input_mask &
         LF_MUHTARI_NTSC_V1_INPUT_CONSOLE_SELECT) != 0U;
    if (selectPulsePending) {
      latestButtons |= LF_MUHTARI_NTSC_V1_INPUT_CONSOLE_SELECT;
    }
  }
  lf_input input = {.struct_size = sizeof(input), .buttons = latestButtons};
  LF_HOST_SESSION_OBSERVE(self, LFHostSessionEventInputSampled, nil, nil,
                          _audioCapacity, latestButtons);
  const lf_status inputStatus = lf_set_input(_instance, &input);
  lf_status advanceStatus = inputStatus;
  if (inputStatus == LF_OK) {
    LF_HOST_SESSION_OBSERVE(self, LFHostSessionEventCoreAdvanceStarted, nil,
                            nil, _audioCapacity, latestButtons);
#if defined(LF_HOST_SESSION_TESTING)
    LFHostSessionRequestMutation requestMutation = nil;
    @synchronized(self) {
      requestMutation = _testingRequestMutation;
      _testingRequestMutation = nil;
    }
    if (requestMutation != nil) {
      requestMutation(&request);
    }
#endif
    advanceStatus = lf_advance(_instance, &request, &result);
    if (advanceStatus == LF_OK && resetPulsePending) {
      @synchronized(self) {
        if (_consumedResetPulseGeneration < resetPulseGeneration) {
          _consumedResetPulseGeneration = resetPulseGeneration;
        }
      }
    }
  }
  [self releaseCoreCall];
#if defined(LF_HOST_SESSION_TESTING)
  if (inputStatus == LF_OK && advanceStatus == LF_OK) {
    LFHostSessionResultMutation mutation = nil;
    @synchronized(self) {
      mutation = _testingResultMutation;
      _testingResultMutation = nil;
    }
    if (mutation != nil) {
      mutation(&result);
    }
  }
#endif
  if (inputStatus == LF_OK && advanceStatus == LF_OK &&
      result.actual_units == 1U && selectPulsePending) {
    @synchronized(self) {
      _consoleSelectPulsePending = NO;
    }
  }
  if (observedResult != NULL) {
    *observedResult = result;
  }
  if (observedInputStatus != NULL) {
    *observedInputStatus = inputStatus;
  }
  if (observedAdvanceStatus != NULL) {
    *observedAdvanceStatus = advanceStatus;
  }
  if (observedSampledButtons != NULL) {
    *observedSampledButtons = latestButtons;
  }
#if defined(LF_HOST_EXPERIMENTAL_NES)
  const BOOL isNES = _selectedProfileKind == LFHostProfileKindNES;
#else
  const BOOL isNES = NO;
#endif
  const BOOL isDMG = _selectedProfileKind == LFHostProfileKindDMG;
  const BOOL zeroWorkHalt =
      (isDMG || isNES) &&
      inputStatus == LF_OK && advanceStatus == LF_OK &&
      result.struct_size == sizeof(result) && result.requested_units == 1U &&
      result.actual_units == 0U && result.overshoot_units == 0U &&
      result.stop_reason == LF_STOP_CORE_HALTED &&
      result.sampled_buttons == 0U &&
      result.video_valid == 0U && result.audio_valid == 0U &&
      result.video_extent_bytes == 0U &&
      result.audio_produced_samples == 0U &&
      result.cumulative_units == _sequence &&
      result.time_unit == _profile.time_unit &&
      result.video_format == _profile.video_format &&
      result.video_width == _profile.video_width &&
      result.video_height == _profile.video_height &&
      result.video_stride_bytes == _videoStrideBytes &&
      lf_host_result_audio_is_supported(&result, _profile.audio_channels) &&
      result.core_ticks_valid == 0U &&
      (isNES ? result.core_tick_time_unit == LF_TIME_NES_HALF_MASTER_TICK &&
                   result.cumulative_core_ticks == _lastCumulativeCoreTicks
             : result.cumulative_core_ticks == 0U);
  if (zeroWorkHalt) {
    LF_HOST_SESSION_OBSERVE(self, LFHostSessionEventAdvanceFinished, nil, nil,
                            _audioCapacity, latestButtons);
    return isNES ? LFHostAdvanceHalted : LFHostAdvanceContinued;
  }
  const BOOL completedStopReasonAllowed =
      result.stop_reason == LF_STOP_BUDGET_REACHED ||
      (isDMG && result.stop_reason == LF_STOP_CORE_HALTED);
  const BOOL videoFormatSupported =
      result.video_format == (_profile.video_format == LF_VIDEO_RGB24
                                  ? LF_VIDEO_RGB24
                                  : LF_VIDEO_INDEX8);
  const BOOL coreTicksSupported =
      isNES ? (result.core_ticks_valid == 1U &&
               result.core_tick_time_unit == LF_TIME_NES_HALF_MASTER_TICK &&
               result.cumulative_core_ticks > _lastCumulativeCoreTicks)
            : (result.core_ticks_valid == 0U &&
               result.cumulative_core_ticks == 0U);
  if (inputStatus != LF_OK || advanceStatus != LF_OK ||
      result.struct_size != sizeof(result) ||
      result.requested_units != 1U || result.actual_units != 1U ||
      result.overshoot_units != 0U || result.video_valid != 1U ||
      result.audio_valid != 1U || !videoFormatSupported ||
      !completedStopReasonAllowed || result.sampled_buttons != latestButtons ||
      result.time_unit != _profile.time_unit ||
      result.video_width != _profile.video_width ||
      result.video_height != _profile.video_height ||
      !lf_host_result_audio_is_supported(&result, _profile.audio_channels) ||
      result.video_stride_bytes != _videoStrideBytes ||
      result.video_extent_bytes != _videoBytes ||
      result.audio_produced_samples > _audioCapacity ||
      (isNES && result.audio_produced_samples < 798U) ||
      result.audio_produced_samples % _profile.audio_channels != 0U ||
      result.cumulative_units != _sequence + 1U || !coreTicksSupported) {
    LF_HOST_SESSION_OBSERVE(self, LFHostSessionEventAdvanceFinished, nil, nil,
                            _audioCapacity, latestButtons);
    return LFHostAdvanceRejected;
  }
  BOOL deliverAudioOutputReady = NO;
  BOOL deliverAudioSubmitted = NO;
#if defined(LF_HOST_SESSION_TESTING)
  const BOOL replayAudio =
      _replayEvidenceEnabled && result.audio_produced_samples > 0U;
  deliverAudioOutputReady = deliverAudioOutputReady || replayAudio;
  deliverAudioSubmitted =
      deliverAudioSubmitted || (replayAudio && _audioOutput != nil);
#endif
#if defined(LF_HOST_DIAGNOSTICS)
  const BOOL diagnosticsAudio =
      _diagnosticsObserver != nil && result.audio_produced_samples > 0U;
  deliverAudioOutputReady = deliverAudioOutputReady || diagnosticsAudio;
  deliverAudioSubmitted =
      deliverAudioSubmitted || (diagnosticsAudio && _audioOutput != nil);
#endif
  if (deliverAudioOutputReady) {
    LF_HOST_SESSION_OBSERVE(self, LFHostSessionEventAudioOutputReady, nil, nil,
                            _audioCapacity, latestButtons);
  }
  if (deliverAudioSubmitted) {
    LF_HOST_SESSION_OBSERVE(self, LFHostSessionEventAudioSubmitted, nil, nil,
                            _audioCapacity, latestButtons);
  }
#if defined(LF_HOST_SESSION_TESTING)
  LFHostSessionVideoMutation videoMutation = nil;
  @synchronized(self) {
    videoMutation = _testingVideoMutation;
    _testingVideoMutation = nil;
  }
  if (videoMutation != nil) {
    videoMutation(_video, _videoBytes);
  }
#endif
  NSData *raw = [NSData dataWithBytes:_video length:_videoBytes];
  LFDisplaySurface *displaySurface = nil;
  if (_profile.video_format == LF_VIDEO_RGB24) {
    displaySurface = [LFDisplayAdapter surfaceForRGB24:raw
                                                 width:(NSUInteger)_profile.video_width
                                                height:(NSUInteger)_profile.video_height
                                              rowBytes:(NSUInteger)_videoStrideBytes
                                            generation:_generation];
  } else {
    displaySurface =
        [LFDisplayAdapter surfaceForRawIndices:raw
                                         width:(NSUInteger)_profile.video_width
                                        height:(NSUInteger)_profile.video_height
                                      rowBytes:(NSUInteger)_videoStrideBytes
                                       palette:_selectedProfileKind ==
                                                       LFHostProfileKindDMG
                                                   ? LFDisplayPaletteDMG
                                                   : LFDisplayPaletteA78
                                    generation:_generation];
  }
  if (displaySurface == nil) {
    LF_HOST_SESSION_OBSERVE(self, LFHostSessionEventAdvanceFinished, nil, nil,
                            _audioCapacity, latestButtons);
    return LFHostAdvanceRejected;
  }
  if (_audioOutput != nil && result.audio_produced_samples > 0U) {
    const BOOL scheduled = isNES
        ? [_audioOutput scheduleNESFrameSamples:_audio count:result.audio_produced_samples]
        : [_audioOutput scheduleSamples:_audio count:result.audio_produced_samples];
    if (!scheduled) {
      LF_HOST_SESSION_OBSERVE(self, LFHostSessionEventAdvanceFinished, nil, nil,
                              _audioCapacity, latestButtons);
      return LFHostAdvanceRejected;
    }
  }
  if (isNES) {
    _lastCumulativeCoreTicks = result.cumulative_core_ticks;
  }
  LFHostFrame *frame = [[LFHostFrame alloc]
      initWithGeneration:_generation
                sequence:++_sequence
     audioProducedSamples:result.audio_produced_samples
               rawIndices:raw
          displaySurface:displaySurface];
  NSData *audioSamples = nil;
  if (LF_HOST_SESSION_HAS_OBSERVER(self)) {
    audioSamples = [NSData dataWithBytes:_audio
                                  length:result.audio_produced_samples *
                                         sizeof(*_audio)];
  }
  LF_HOST_SESSION_OBSERVE(self, LFHostSessionEventAdvanceFinished, frame,
                          audioSamples, _audioCapacity, latestButtons);
  [self publishFrame:frame];
  return LFHostAdvanceContinued;
}

- (LFHostAdvanceOutcome)advanceOne {
  return [self advanceOneWithResult:NULL
                        inputStatus:NULL
                      advanceStatus:NULL
                     sampledButtons:NULL];
}

#if defined(LF_HOST_SESSION_TESTING)
- (void)readConsoleSelectPulseForTesting:(void (^)(BOOL pending))completion {
  dispatch_async(_queue, ^{
    BOOL pending = NO;
    @synchronized(self) {
      pending = self->_consoleSelectPulsePending;
    }
    dispatch_async(self->_callbackQueue, ^{
      completion(pending);
    });
  });
}

- (void)attemptAdvanceForTestingWithRequestMutation:
            (LFHostSessionRequestMutation)requestMutation
    completion:(LFHostSessionAdvanceAttemptCompletion)completion {
  if (completion == nil) {
    return;
  }
  dispatch_async(_queue, ^{
    BOOL canAttempt = NO;
    @synchronized(self) {
      canAttempt = self->_manualTimerDelivery && self->_opened &&
                   self->_timerStarted && !self->_paused &&
                   !self->_stopping && !self->_stopQueued &&
                   !self->_stopFinished && self->_instance != NULL &&
                   self->_testingRequestMutation == nil;
      if (canAttempt) {
        self->_testingRequestMutation = [requestMutation copy];
      }
    }
    lf_run_result result = {.struct_size = sizeof(result)};
    lf_status inputStatus = LF_INVALID_ARGUMENT;
    lf_status advanceStatus = LF_INVALID_ARGUMENT;
    uint32_t sampledButtons = 0U;
    BOOL advanced = NO;
    if (canAttempt) {
      advanced = [self advanceOneWithResult:&result
                                inputStatus:&inputStatus
                              advanceStatus:&advanceStatus
                             sampledButtons:&sampledButtons] ==
                 LFHostAdvanceContinued;
    }
    BOOL selectPending = NO;
    @synchronized(self) {
      selectPending = self->_consoleSelectPulsePending;
    }
    dispatch_async(self->_callbackQueue, ^{
      completion(advanced, inputStatus, advanceStatus, result,
                 sampledButtons, selectPending);
    });
  });
}
#endif

- (void)publishFrame:(LFHostFrame *)frame {
  BOOL scheduleMain = NO;
  @synchronized(self) {
    if (_stopping) {
      return;
    }
    _latestFrame = frame;
    if (!_mainInvalidationPending) {
      _mainInvalidationPending = YES;
      scheduleMain = YES;
    }
  }
  if (!scheduleMain) {
    return;
  }
  LF_HOST_SESSION_OBSERVE(self, LFHostSessionEventFrameInvalidationScheduled,
                          frame, nil, 0U, 0U);
  dispatch_async(_callbackQueue, ^{
    LFHostFrame *latest = nil;
    @synchronized(self) {
      latest = self->_latestFrame;
      self->_latestFrame = nil;
      self->_mainInvalidationPending = NO;
      if (self->_stopping || latest.generation != self->_generation) {
        latest = nil;
      }
    }
    if (latest != nil && self.frameHandler != nil) {
      self.frameHandler(latest);
    }
  });
}

#if defined(LF_HOST_SESSION_TESTING)
- (BOOL)enableManualTimerDeliveryForTesting {
  @synchronized(self) {
    if (_stopping || _opened || _timerStarted) {
      return NO;
    }
    _manualTimerDelivery = YES;
  }
  return YES;
}

- (BOOL)enableCatchUpFaultForTesting {
  @synchronized(self) {
    if (_stopping || _opened || _timerStarted) {
      return NO;
    }
    _testAdvanceOneOverdueDeadline = YES;
  }
  return YES;
}

- (void)deliverTimerForTestingWithCompletion:(dispatch_block_t)completion {
  dispatch_async(_queue, ^{
    [self handleTimer];
    if (completion != nil) {
      dispatch_async(self->_callbackQueue, completion);
    }
  });
}

- (void)readTimingStateForTesting:
    (void (^)(uint64_t nextIndex, uint64_t deadline, BOOL active))completion {
  dispatch_async(_queue, ^{
    const uint64_t nextIndex = self->_nextDeadlineIndex;
    const uint64_t deadline = self->_testScheduledDeadline;
    BOOL active = NO;
    @synchronized(self) {
      active = self->_timerStarted && !self->_paused && !self->_stopping;
    }
    dispatch_async(self->_callbackQueue, ^{
      completion(nextIndex, deadline, active);
    });
  });
}

- (void)readPauseStateForTesting:(void (^)(BOOL paused))completion {
  dispatch_async(_queue, ^{
    const BOOL paused = self->_paused;
    dispatch_async(self->_callbackQueue, ^{
      completion(paused);
    });
  });
}

- (void)barrierOwnerForTesting:(dispatch_block_t)completion {
  dispatch_async(_queue, completion);
}
#endif

- (BOOL)startTimer {
  @synchronized(self) {
    if (_stopping || _timerStarted) {
      return NO;
    }
    _timerStarted = YES;
    _paused = NO;
    BOOL createTimer = YES;
#if defined(LF_HOST_SESSION_TESTING)
    createTimer = !_manualTimerDelivery;
#endif
    if (createTimer) {
      _timer = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0U, 0U, _queue);
      if (_timer == nil) {
        _timerStarted = NO;
        return NO;
      }
      __weak LFHostSession *weakSelf = self;
      dispatch_source_set_event_handler(_timer, ^{
        [weakSelf handleTimer];
      });
      dispatch_resume(_timer);
    }
  }
  _nextDeadlineIndex = 1U;
  if (![self scheduleNextDeadline]) {
    return NO;
  }
  return YES;
}

- (BOOL)scheduleNextDeadline {
  BOOL active = NO;
  BOOL manual = NO;
  @synchronized(self) {
    active = _timerStarted && !_paused && !_stopping;
#if defined(LF_HOST_SESSION_TESTING)
    manual = _manualTimerDelivery;
#endif
  }
  if (!active) {
    return NO;
  }
  const uint64_t now = [self currentTime];
  const uint32_t rateNumerator =
      lf_host_rate_numerator(_selectedProfileKind, &_profile);
  const uint32_t rateDenominator =
      lf_host_rate_denominator(_selectedProfileKind, &_profile);
  uint64_t deadline = 0U;
  if (!lf_deadline(_clockOrigin, _nextDeadlineIndex,
                   rateNumerator, rateDenominator, &deadline)) {
    return NO;
  }
  if (deadline <= now) {
    BOOL advanceOneOverdueDeadline = NO;
#if defined(LF_HOST_SESSION_TESTING)
    advanceOneOverdueDeadline = _testAdvanceOneOverdueDeadline;
#endif
    if (advanceOneOverdueDeadline) {
      if (_nextDeadlineIndex == UINT64_MAX) {
        return NO;
      }
      ++_nextDeadlineIndex;
    } else {
      const __uint128_t elapsed =
          now >= _clockOrigin ? now - _clockOrigin : 0U;
      const __uint128_t periodDenominator =
          (__uint128_t)rateDenominator * UINT64_C(1000000000);
      __uint128_t next =
                         (elapsed * rateNumerator) /
                             periodDenominator +
                         1U;
      if (next <= _nextDeadlineIndex) {
        next = (__uint128_t)_nextDeadlineIndex + 1U;
      }
      if (next > UINT64_MAX) {
        return NO;
      }
      _nextDeadlineIndex = (uint64_t)next;
    }
    if (!lf_deadline(_clockOrigin, _nextDeadlineIndex,
                     rateNumerator, rateDenominator, &deadline)) {
      return NO;
    }
  }
  const uint64_t delay = deadline > now ? deadline - now : 1U;
  const int64_t boundedDelay = delay > (uint64_t)INT64_MAX
                                   ? INT64_MAX
                                   : (int64_t)delay;
#if defined(LF_HOST_SESSION_TESTING)
  _testScheduledDeadline = deadline;
#endif
  if (manual) {
    return YES;
  }
  dispatch_source_set_timer(_timer, dispatch_time(DISPATCH_TIME_NOW, boundedDelay),
                            DISPATCH_TIME_FOREVER, 0U);
  return YES;
}

- (void)handleTimer {
  BOOL active = NO;
  @synchronized(self) {
    active = _timerStarted && !_paused && !_stopping;
  }
  if (!active) {
    return;
  }
  const uint64_t now = [self currentTime];
  const uint32_t rateNumerator =
      lf_host_rate_numerator(_selectedProfileKind, &_profile);
  const uint32_t rateDenominator =
      lf_host_rate_denominator(_selectedProfileKind, &_profile);
  uint64_t deadline = 0U;
  if (!lf_deadline(_clockOrigin, _nextDeadlineIndex,
                   rateNumerator, rateDenominator, &deadline)) {
    [self failSteadyUpdatesWithError:lf_session_error(
        LFHostSessionErrorScheduler,
        @"The profile scheduler could not continue.", nil, nil)];
    return;
  }
  if (now < deadline) {
    if (![self scheduleNextDeadline]) {
      [self failSteadyUpdatesWithError:lf_session_error(
          LFHostSessionErrorScheduler,
          @"The profile scheduler could not continue.", nil, nil)];
    }
    return;
  }
  const LFHostAdvanceOutcome outcome = [self advanceOne];
  if (outcome != LFHostAdvanceContinued) {
    [self failSteadyUpdatesWithError:lf_session_advance_end_error(
        outcome, @"A profile interval failed during playback.")];
    return;
  }
  if (_nextDeadlineIndex < UINT64_MAX) {
    ++_nextDeadlineIndex;
  }
  if (![self scheduleNextDeadline]) {
    [self failSteadyUpdatesWithError:lf_session_error(
        LFHostSessionErrorScheduler,
        @"The profile scheduler could not continue.", nil, nil)];
  }
}

- (void)failSteadyUpdatesWithError:(NSError *)error {
  LFHostSteadyUpdateFailureHandler handler = nil;
  @synchronized(self) {
    if (_steadyUpdateFailureDelivered || _stopping) {
      return;
    }
    _steadyUpdateFailureDelivered = YES;
    handler = _steadyUpdateFailureHandler;
    _steadyUpdateFailureHandler = nil;
  }
  [self stopWithCompletion:^{
    if (handler != nil) {
      handler(error);
    }
  }];
}

- (void)reportBatterySaveOutcome:(LFHostBatterySaveOutcome)outcome
                            error:(NSError *)error {
  LFHostBatterySaveOutcomeHandler handler = nil;
  @synchronized(self) {
    if (_batterySaveOutcomeDelivered) {
      return;
    }
    _batterySaveOutcomeDelivered = YES;
    handler = [_batterySaveOutcomeHandler copy];
  }
  if (handler != nil) {
    dispatch_async(_callbackQueue, ^{
      handler(outcome, error);
    });
  }
}

- (void)prepareBatterySaveForLoadedContent:(NSData *)contentBytes {
#if defined(LF_HOST_DUAL_PROFILE)
  NSString *profileID = _profile.profile_id != NULL
      ? [NSString stringWithUTF8String:_profile.profile_id]
      : nil;
  NSString *configurationID = _profile.effective_configuration_id != NULL
      ? [NSString stringWithUTF8String:_profile.effective_configuration_id]
      : nil;
  const NSUInteger expectedExtent = lf_battery_save_extent_for_profile(
      _selectedProfileKind, profileID, configurationID);
  if (expectedExtent == 0U) {
    return;
  }
  NSMutableData *currentPayload =
      [NSMutableData dataWithLength:expectedExtent];
  lf_media_info mediaInfo = {.struct_size = sizeof(mediaInfo)};
  if (![self reserveCoreCall]) {
    NSError *error = [NSError errorWithDomain:LFHostSessionErrorDomain
                                         code:LFHostSessionErrorInvalidRequest
                                     userInfo:@{NSLocalizedDescriptionKey :
                                                    @"Battery persistence could not inspect loaded media."}];
    [self reportBatterySaveOutcome:LFHostBatterySaveOutcomeRejected
                             error:error];
    return;
  }
  const lf_status mediaStatus = lf_copy_media(
      _instance, currentPayload.mutableBytes, currentPayload.length, &mediaInfo);
  [self releaseCoreCall];
  /* Unsupported media, such as an unclassified Game Gear ROM or an
     unqualified mapper/geometry, simply has no persistent-save route. Other
     failures on a selected save route are surfaced through the existing
     battery-save outcome channel. */
  if (mediaStatus == LF_UNSUPPORTED) {
    return;
  }
  if (mediaStatus != LF_OK) {
    NSError *error = [NSError errorWithDomain:LFHostSessionErrorDomain
                                         code:LFHostSessionErrorProfile
                                     userInfo:@{NSLocalizedDescriptionKey :
                                                    @"Battery persistence could not inspect the selected media."}];
    [self reportBatterySaveOutcome:LFHostBatterySaveOutcomeRejected
                             error:error];
    return;
  }
  if (mediaInfo.identity == NULL ||
      mediaInfo.struct_size != sizeof(mediaInfo) ||
      mediaInfo.extent_bytes != expectedExtent) {
    NSError *error = [NSError errorWithDomain:LFHostSessionErrorDomain
                                         code:LFHostSessionErrorProfile
                                     userInfo:@{NSLocalizedDescriptionKey :
                                                    @"The selected media is not eligible for battery saves."}];
    [self reportBatterySaveOutcome:LFHostBatterySaveOutcomeRejected
                             error:error];
    return;
  }
  NSString *mediaIdentity = [NSString stringWithUTF8String:mediaInfo.identity];
  if (mediaIdentity.length == 0U) {
    NSError *error = [NSError errorWithDomain:LFHostSessionErrorDomain
                                         code:LFHostSessionErrorProfile
                                     userInfo:@{NSLocalizedDescriptionKey :
                                                    @"The selected media identity is not eligible for battery saves."}];
    [self reportBatterySaveOutcome:LFHostBatterySaveOutcomeRejected
                             error:error];
    return;
  }
  NSError *error = nil;
  LFHostBatterySaveIdentity *identity =
      [[LFHostBatterySaveIdentity alloc]
          initWithProfileID:profileID
          configurationID:configurationID
          contentBytes:contentBytes
          mediaIdentity:mediaIdentity
          mediaExtent:mediaInfo.extent_bytes
          error:&error];
  if (identity == nil) {
    [self reportBatterySaveOutcome:LFHostBatterySaveOutcomeRejected
                             error:error];
    return;
  }
  NSURL *testRoot = nil;
#if defined(LF_HOST_SESSION_TESTING)
  @synchronized(self) {
    testRoot = _batterySaveRootURLForTesting;
  }
#endif
  LFHostBatterySaveStore *store = testRoot != nil
      ? [[LFHostBatterySaveStore alloc] initWithRootURL:testRoot error:&error]
      : [LFHostBatterySaveStore applicationStoreWithError:&error];
  if (store == nil) {
    [self reportBatterySaveOutcome:LFHostBatterySaveOutcomeRejected
                             error:error];
    return;
  }
  NSData *recordVersion = nil;
  NSData *savedPayload = [store readPayloadForIdentity:identity
                                        recordVersion:&recordVersion
                                                error:&error];
  if (error != nil) {
    [self reportBatterySaveOutcome:LFHostBatterySaveOutcomeRejected
                             error:error];
    return;
  }
  if (savedPayload != nil) {
    if (![self reserveCoreCall]) {
      error = [NSError errorWithDomain:LFHostSessionErrorDomain
                                  code:LFHostSessionErrorInvalidRequest
                              userInfo:@{NSLocalizedDescriptionKey :
                                             @"The saved battery media could not be restored."}];
      [self reportBatterySaveOutcome:LFHostBatterySaveOutcomeRejected
                               error:error];
      return;
    }
    const lf_status importStatus = lf_import_media(
        _instance, identity.mediaIdentity.UTF8String,
        savedPayload.bytes, savedPayload.length);
    [self releaseCoreCall];
    if (importStatus != LF_OK) {
      error = [NSError errorWithDomain:LFHostSessionErrorDomain
                                  code:LFHostSessionErrorProfile
                              userInfo:@{NSLocalizedDescriptionKey :
                                             @"The saved battery media was rejected by the selected profile."}];
      [self reportBatterySaveOutcome:LFHostBatterySaveOutcomeRejected
                               error:error];
      return;
    }
    LF_HOST_SESSION_OBSERVE(self, LFHostSessionEventBatteryImportFinished, nil,
                            nil, 0U, 0U);
  }
  _batterySaveIdentity = identity;
  _batterySaveExpectedRecordVersion = recordVersion;
  _batterySaveStore = store;
  _batterySavePersistenceEnabled = YES;
#else
  (void)contentBytes;
#endif
}

- (void)saveBatteryMediaBeforeDestroy {
#if defined(LF_HOST_DUAL_PROFILE)
  if (!_batterySavePersistenceEnabled || _batterySaveStore == nil ||
      _batterySaveIdentity == nil || _instance == NULL) {
    return;
  }
  _batterySavePersistenceEnabled = NO;
  NSMutableData *payload =
      [NSMutableData dataWithLength:_batterySaveIdentity.mediaExtent];
  lf_media_info mediaInfo = {.struct_size = sizeof(mediaInfo)};
  const lf_status copyStatus = lf_copy_media(
      _instance, payload.mutableBytes, payload.length, &mediaInfo);
  if (copyStatus != LF_OK || mediaInfo.identity == NULL ||
      mediaInfo.struct_size != sizeof(mediaInfo) ||
      mediaInfo.extent_bytes != _batterySaveIdentity.mediaExtent ||
      strcmp(mediaInfo.identity,
             _batterySaveIdentity.mediaIdentity.UTF8String) != 0) {
    NSError *error = [NSError errorWithDomain:LFHostSessionErrorDomain
                                         code:LFHostSessionErrorProfile
                                     userInfo:@{NSLocalizedDescriptionKey :
                                                    @"The selected battery media changed before it could be saved."}];
    [self reportBatterySaveOutcome:LFHostBatterySaveOutcomeWriteFailed
                             error:error];
    return;
  }
  NSError *error = nil;
  if (![_batterySaveStore writePayload:payload
                           forIdentity:_batterySaveIdentity
                 expectedRecordVersion:_batterySaveExpectedRecordVersion
                                  error:&error]) {
    const LFHostBatterySaveOutcome outcome =
        [error.domain isEqualToString:LFHostBatterySaveErrorDomain] &&
                error.code == LFHostBatterySaveErrorConflict
            ? LFHostBatterySaveOutcomeConflict
            : LFHostBatterySaveOutcomeWriteFailed;
    [self reportBatterySaveOutcome:outcome
                             error:error];
  } else {
    LF_HOST_SESSION_OBSERVE(self, LFHostSessionEventBatteryExportFinished, nil,
                            nil, 0U, 0U);
  }
#endif
}

- (void)setBatterySaveOutcomeHandler:
    (LFHostBatterySaveOutcomeHandler)handler {
  @synchronized(self) {
    _batterySaveOutcomeHandler = [handler copy];
  }
}

- (void)openContentAtPath:(NSString *)path
   selectProfileFromContent:(BOOL)selectProfileFromContent
                completion:(LFHostCompletion)completion {
  [self openContentAtPath:path
      selectProfileFromContent:selectProfileFromContent
                 genesisSRAM:NO
       expectedContentDigest:nil
    expectedConfigurationID:nil
                   completion:completion];
}

- (void)openContentAtPath:(NSString *)path
   selectProfileFromContent:(BOOL)selectProfileFromContent
              genesisSRAM:(BOOL)genesisSRAM
     expectedContentDigest:(NSString *)expectedContentDigest
  expectedConfigurationID:(NSString *)expectedConfigurationID
                completion:(LFHostCompletion)completion {
  [self openContentAtPath:path
      selectProfileFromContent:selectProfileFromContent
                   genesisSRAM:genesisSRAM
          expectedContentDigest:expectedContentDigest
       expectedConfigurationID:expectedConfigurationID
               preloadedContent:nil
                     completion:completion];
}

- (void)openContentAtPath:(NSString *)path
   selectProfileFromContent:(BOOL)selectProfileFromContent
              genesisSRAM:(BOOL)genesisSRAM
     expectedContentDigest:(NSString *)expectedContentDigest
  expectedConfigurationID:(NSString *)expectedConfigurationID
          preloadedContent:(NSData *)preloadedContent
                completion:(LFHostCompletion)completion {
  BOOL canOpen = NO;
  @synchronized(self) {
    canOpen = path.length > 0U && !_stopping && !_opening && !_opened;
    if (canOpen) {
      _opening = YES;
      _genesisSRAMForOpen = genesisSRAM;
      _batterySaveStore = nil;
      _batterySaveIdentity = nil;
      _batterySaveExpectedRecordVersion = nil;
      _batterySavePersistenceEnabled = NO;
      _batterySaveOutcomeDelivered = NO;
      _retainedContentDigest = nil;
#if defined(LF_HOST_DIAGNOSTICS)
      _retainedContentByteLength = 0U;
#endif
    }
#if defined(LF_HOST_SESSION_TESTING)
    else if (path.length == 0U && !_stopping && !_opening && !_opened) {
      /* An empty-path rejection is terminal for this configuration attempt.
         Drop test callbacks here so a block that captured the session cannot
         keep the rejected session alive through a retain cycle. */
      _testingProfileMutation = nil;
      _testingResultMutation = nil;
      _testingConfigurationSet = NO;
    }
#endif
  }
  if (!canOpen) {
    [self deliverOpenCompletion:completion success:NO
                          error:lf_session_error(
                                    LFHostSessionErrorInvalidRequest,
                                    @"The selected content could not be opened.",
                                    nil, nil)];
    return;
  }
  dispatch_async(_queue, ^{
    if ([self isStopping]) {
      [self stopWithCompletion:^{
        [self deliverOpenCompletion:completion success:NO
                              error:lf_session_error(
                                        LFHostSessionErrorInvalidRequest,
                                        @"The selected content could not be opened.",
                                        nil, nil)];
      }];
      return;
    }
    self->_profile = (lf_profile){.struct_size = sizeof(self->_profile)};
    NSData *contentBytes = nil;
    if (selectProfileFromContent) {
      NSError *readerError = nil;
      const BOOL nesExtension =
          [path.pathExtension caseInsensitiveCompare:@"nes"] == NSOrderedSame;
#if defined(LF_HOST_EXPERIMENTAL_NES)
      const size_t maximumContentBytes =
          nesExtension ? (size_t)67108864U
#if defined(LF_HOST_CORE_WAVE)
                       : lf_selected_content_limit(path);
#else
                       : (size_t)1048704U;
#endif
#else
      if (nesExtension) {
        [self stopWithCompletion:^{
          [self deliverOpenCompletion:completion success:NO
                                error:lf_session_error(
                                          LFHostSessionErrorLoad,
                                          @"The selected content could not be loaded.",
                                          nil, nil)];
        }];
        return;
      }
#if defined(LF_HOST_CORE_WAVE)
      const size_t maximumContentBytes = lf_selected_content_limit(path);
#else
      const size_t maximumContentBytes = 1048704U;
#endif
#endif
      contentBytes = preloadedContent != nil
          ? [preloadedContent copy]
          : [self->_contentReader readAtPath:path
                                maximumBytes:maximumContentBytes
                                       error:&readerError];
      if (contentBytes == nil) {
#if defined(LF_HOST_EXPERIMENTAL_NES)
        const BOOL experimentalNES = nesExtension;
#else
        const BOOL experimentalNES = NO;
#endif
        NSError *error =
            lf_session_content_read_error(readerError, experimentalNES);
        [self stopWithCompletion:^{
          [self deliverOpenCompletion:completion success:NO error:error];
        }];
        return;
      }
      {
        /* Retain a one-time digest of the already-read bounded bytes as soon as
           the read succeeds, before any profile-kind or match rejection, so a
           profile rejection can still carry the content fact it actually
           reached. A read failure leaves the digest nil. */
        NSString *digest = lf_session_sha256(contentBytes);
        const NSUInteger byteLength = contentBytes.length;
        @synchronized(self) {
          self->_retainedContentDigest = digest;
#if defined(LF_HOST_DIAGNOSTICS)
          self->_retainedContentByteLength = digest != nil ? byteLength : 0U;
#else
          (void)byteLength;
#endif
        }
        if (expectedContentDigest != nil &&
            (digest == nil ||
             [digest caseInsensitiveCompare:expectedContentDigest] !=
                 NSOrderedSame)) {
          contentBytes = nil;
          [self stopWithCompletion:^{
            [self deliverOpenCompletion:completion success:NO
                                  error:lf_session_error(
                                            LFHostSessionErrorContentChanged,
                                            @"The selected content changed before it could be reopened.",
                                            nil, nil)];
          }];
          return;
        }
      }
      BOOL cgbOnly = NO;
      const LFHostProfileKind kind =
          lf_profile_kind_for_content(contentBytes, path, &cgbOnly);
      if (cgbOnly) {
        contentBytes = nil;
        [self stopWithCompletion:^{
          [self deliverOpenCompletion:completion success:NO
                                error:lf_session_error(
                                          LFHostSessionErrorUnsupportedCGB,
                                          @"Color handheld content is not supported.",
                                          nil, nil)];
        }];
        return;
      }
      if (kind == LFHostProfileKindUnknown) {
        contentBytes = nil;
        [self stopWithCompletion:^{
          [self deliverOpenCompletion:completion success:NO
                                error:lf_session_error(
                                          LFHostSessionErrorLoad,
                                          @"The selected content could not be loaded.",
                                          nil, nil)];
        }];
        return;
      }
      @synchronized(self) {
        self->_selectedProfileKind = kind;
      }
    } else {
#if defined(LF_HOST_PROFILE_PAL)
      @synchronized(self) {
        self->_selectedProfileKind = LFHostProfileKindPAL;
      }
#else
      @synchronized(self) {
        self->_selectedProfileKind = LFHostProfileKindA78;
      }
#endif
    }
    if (![self reserveCoreCall]) {
      [self stopWithCompletion:^{
        [self deliverOpenCompletion:completion success:NO
                              error:lf_session_error(
                                        LFHostSessionErrorInvalidRequest,
                                        @"The selected content could not be opened.",
                                        nil, nil)];
      }];
      return;
    }
    const char *profileID = NULL;
    const char *configurationID = NULL;
    const char *profileQueryConfigurationID = NULL;
#if defined(LF_HOST_EXPERIMENTAL_NES)
    if (self->_selectedProfileKind == LFHostProfileKindNES) {
      profileID = "nesturbator-ntsc-v1";
      configurationID = "nesturbator-default";
    } else
#endif
    if (self->_selectedProfileKind == LFHostProfileKindDMG) {
      profileID = "gabbaboy-dmg-v1";
      configurationID = "gabbaboy-dmg-default";
    } else if (self->_selectedProfileKind == LFHostProfileKindPAL) {
      profileID = "muhtari-pal-v1";
      configurationID = "muhtari-pal-joystick-default";
    }
#if defined(LF_HOST_CORE_WAVE)
    else if (lf_host_core_wave_contract(self->_selectedProfileKind) != NULL) {
      const LFHostCoreWaveProfileContract *contract =
          lf_host_core_wave_contract(self->_selectedProfileKind);
      profileID = contract->profileID;
      configurationID =
          self->_selectedProfileKind == LFHostProfileKindGenesis &&
                  self->_genesisSRAMForOpen
              ? "genewhip-va3-ntsc-u-sram8k"
              : contract->configurationID;
    }
#endif
    else {
      profileID = "muhtari-ntsc-v1";
      configurationID = "muhtari-ntsc-joystick-default";
    }
    profileQueryConfigurationID = configurationID;
#if defined(LF_HOST_EXPERIMENTAL_NES)
    if (self->_selectedProfileKind == LFHostProfileKindNES) {
      /* API 1 queries Nesturbator metadata at profile scope; its named default
         configuration is checked through effective_configuration_id and load. */
      profileQueryConfigurationID = NULL;
    }
#endif
    if (expectedConfigurationID != nil &&
        (configurationID == NULL ||
         ![expectedConfigurationID
             isEqualToString:[NSString stringWithUTF8String:configurationID]])) {
      [self stopWithCompletion:^{
        [self deliverOpenCompletion:completion success:NO
                              error:lf_session_error(
                                        LFHostSessionErrorProfile,
                                        @"The selected configuration changed before it could be reopened.",
                                        nil, nil)];
      }];
      return;
    }
    lf_status profileStatus =
        lf_get_profile(profileID, profileQueryConfigurationID, &self->_profile);
    static const lf_capability requiredCapabilities[] = {
        LF_CAP_LOGICAL_INPUT,
        LF_CAP_BOUNDED_EXECUTION,
        LF_CAP_SOFTWARE_VIDEO,
        LF_CAP_AUDIO,
    };
    BOOL capabilitiesSupported = profileStatus == LF_OK;
    if (capabilitiesSupported) {
      for (size_t index = 0U;
           index < sizeof(requiredCapabilities) / sizeof(requiredCapabilities[0]);
           ++index) {
        uint32_t supported = 0U;
        const lf_status capabilityStatus = lf_get_capability(
            profileID, profileQueryConfigurationID, requiredCapabilities[index],
            &supported);
        if (capabilityStatus != LF_OK || supported != 1U) {
          profileStatus = capabilityStatus;
          capabilitiesSupported = NO;
          break;
        }
      }
    }
    [self releaseCoreCall];
#if defined(LF_HOST_SESSION_TESTING)
    if (profileStatus == LF_OK) {
      LFHostSessionProfileMutation mutation = nil;
      @synchronized(self) {
        mutation = self->_testingProfileMutation;
        self->_testingProfileMutation = nil;
      }
      if (mutation != nil) {
        mutation(&self->_profile);
      }
    }
#endif
    NSString *message = nil;
    if (profileStatus != LF_OK || !capabilitiesSupported ||
        ![self profileIsSupported:&message] ||
        (expectedConfigurationID != nil &&
         (self->_profile.effective_configuration_id == NULL ||
          ![expectedConfigurationID
              isEqualToString:[NSString stringWithUTF8String:
                                              self->_profile.effective_configuration_id]]))) {
      if (message == nil) {
        message = expectedConfigurationID != nil &&
                          self->_profile.effective_configuration_id != NULL
                      ? @"The selected configuration changed before it could be reopened."
                      : capabilitiesSupported
                      ? @"The installed profile is unavailable."
                      : @"The installed profile lacks required capabilities.";
      }
      [self stopWithCompletion:^{
        [self deliverOpenCompletion:completion
                            success:NO
                              error:lf_session_error(
                                        LFHostSessionErrorProfile, message,
                                        @(profileStatus), nil)];
      }];
      return;
    }
    if (self->_audioOutputFactory != nil) {
      self->_audioOutput = self->_audioOutputFactory(
          self->_profile.audio_channels,
          self->_profile.max_audio_samples_per_call);
      self->_audioOutputFactory = nil;
      if (self->_audioOutput == nil ||
          self->_audioOutput.maximumSampleCount !=
              self->_profile.max_audio_samples_per_call ||
          self->_audioOutput.channelCount != self->_profile.audio_channels) {
        [self stopWithCompletion:^{
          [self deliverOpenCompletion:completion success:NO
                                error:lf_session_error(
                                          LFHostSessionErrorOutputAllocation,
                                          @"The session audio output could not be created.",
                                          nil, nil)];
        }];
        return;
      }
      [self->_audioOutput setMuted:self->_audioMuted];
    }
    NSError *readerError = nil;
    if (contentBytes == nil) {
      contentBytes = [self->_contentReader
          readAtPath:path
        maximumBytes:self->_profile.max_content_bytes
               error:&readerError];
    } else if (contentBytes.length > self->_profile.max_content_bytes) {
      readerError = [NSError errorWithDomain:LFHostSessionErrorDomain
                                         code:LFHostSessionErrorReader
                                     userInfo:@{NSLocalizedDescriptionKey :
                                                    @"The selected content exceeds the profile limit."}];
      contentBytes = nil;
    }
    if (contentBytes == nil) {
      NSError *error = lf_session_content_read_error(readerError, NO);
      [self stopWithCompletion:^{
        [self deliverOpenCompletion:completion success:NO error:error];
      }];
      return;
    }
    {
      /* Retain the one-time digest immediately after this successful read, so
         an explicit-profile match rejection below still records the content
         facts it reached. A read failure above leaves the digest nil. */
      NSString *digest = lf_session_sha256(contentBytes);
      const NSUInteger byteLength = contentBytes.length;
      @synchronized(self) {
        self->_retainedContentDigest = digest;
#if defined(LF_HOST_DIAGNOSTICS)
        self->_retainedContentByteLength = digest != nil ? byteLength : 0U;
#else
        (void)byteLength;
#endif
      }
      if (expectedContentDigest != nil &&
          (digest == nil ||
           [digest caseInsensitiveCompare:expectedContentDigest] !=
               NSOrderedSame)) {
        contentBytes = nil;
        [self stopWithCompletion:^{
          [self deliverOpenCompletion:completion success:NO
                                error:lf_session_error(
                                          LFHostSessionErrorContentChanged,
                                          @"The selected content changed before it could be reopened.",
                                          nil, nil)];
        }];
        return;
      }
    }
    /* Reject content that cannot match the selected profile before any core
       instance exists. The explicit-profile route has no prior detection step,
       so without this a malformed or unsupported file still allocates a core
       and only fails at load. The panel oracle expects profile-detection
       errors to stop before core creation. */
    const LFHostProfileKind detectedKind =
        lf_profile_kind_for_content(contentBytes, path, NULL);
    const BOOL selectedIsA78 =
        self->_selectedProfileKind == LFHostProfileKindA78 ||
        self->_selectedProfileKind == LFHostProfileKindPAL;
    const BOOL contentMatchesSelected =
        selectedIsA78 ? detectedKind == LFHostProfileKindA78
                      : detectedKind == self->_selectedProfileKind;
    if (!contentMatchesSelected) {
      contentBytes = nil;
      [self stopWithCompletion:^{
        [self deliverOpenCompletion:completion success:NO
                              error:lf_session_error(
                                        LFHostSessionErrorLoad,
                                        @"The selected content could not be loaded.",
                                        nil, nil)];
      }];
      return;
    }
    if (![self reserveCoreCall]) {
      contentBytes = nil;
      [self stopWithCompletion:^{
        [self deliverOpenCompletion:completion success:NO
                              error:lf_session_error(
                                        LFHostSessionErrorInvalidRequest,
                                        @"The selected content could not be opened.",
                                        nil, nil)];
      }];
      return;
    }
    lf_status status = lf_create(profileID, NULL, &self->_instance);
    [self releaseCoreCall];
    if (self->_instance != NULL) {
      LF_HOST_SESSION_OBSERVE(self, LFHostSessionEventInstanceCreated, nil,
                              nil, 0U, 0U);
    }
    if (status != LF_OK || self->_instance == NULL) {
      contentBytes = nil;
      [self stopWithCompletion:^{
        [self deliverOpenCompletion:completion success:NO
                              error:lf_session_error(
                                        LFHostSessionErrorCreate,
                                        @"The session could not be created.",
                                        @(status), nil)];
      }];
      return;
    }
    lf_load_request load = {
        .struct_size = sizeof(load),
        .content_data = contentBytes.bytes,
        .content_size_bytes = contentBytes.length,
        .configuration_id = configurationID,
    };
    lf_load_result loaded = {.struct_size = sizeof(loaded)};
    if (![self reserveCoreCall]) {
      contentBytes = nil;
      [self stopWithCompletion:^{
        [self deliverOpenCompletion:completion success:NO
                              error:lf_session_error(
                                        LFHostSessionErrorLoad,
                                        @"The selected content could not be loaded.",
                                        nil, nil)];
      }];
      return;
    }
    LF_HOST_SESSION_OBSERVE(self, LFHostSessionEventLoadStarted, nil, nil, 0U,
                            0U);
    status = lf_load(self->_instance, &load, &loaded);
    [self releaseCoreCall];
    const BOOL loadAccepted =
        status == LF_OK && loaded.loaded == 1U &&
        loaded.content_size_bytes == load.content_size_bytes;
    if (loadAccepted) {
      [self prepareBatterySaveForLoadedContent:contentBytes];
    }
    contentBytes = nil;
    LF_HOST_SESSION_OBSERVE(self, LFHostSessionEventContentReleased, nil, nil,
                            0U, 0U);
    LF_HOST_SESSION_OBSERVE(self, LFHostSessionEventLoadFinished, nil, nil, 0U,
                            0U);
    if (!loadAccepted) {
      [self stopWithCompletion:^{
        [self deliverOpenCompletion:completion success:NO
                              error:lf_session_error(
                                        LFHostSessionErrorLoad,
                                        @"The selected content could not be loaded.",
                                        @(status), nil)];
      }];
      return;
    }
    LF_HOST_SESSION_OBSERVE(self, LFHostSessionEventLoadAccepted, nil, nil, 0U,
                            0U);
    const size_t videoWidth = (size_t)self->_profile.video_width;
    const size_t videoHeight = (size_t)self->_profile.video_height;
    const size_t bytesPerPixel =
        (size_t)self->_profile.video_bytes_per_pixel;
    const size_t minimumStride =
        self->_profile.min_video_stride_bytes;
    if (videoWidth == 0U || videoHeight == 0U || bytesPerPixel == 0U ||
        videoWidth > SIZE_MAX / bytesPerPixel ||
        minimumStride < videoWidth * bytesPerPixel ||
        minimumStride > SIZE_MAX / videoHeight) {
      contentBytes = nil;
      [self stopWithCompletion:^{
        [self deliverOpenCompletion:completion success:NO
                              error:lf_session_error(
                                        LFHostSessionErrorProfile,
                                        @"The installed profile has invalid video dimensions.",
                                        nil, nil)];
      }];
      return;
    }
    self->_videoStrideBytes = minimumStride;
    self->_videoBytes = self->_videoStrideBytes * videoHeight;
    self->_audioCapacity = self->_profile.max_audio_samples_per_call;
    self->_video = (uint8_t *)[self allocateOutputCount:self->_videoBytes
                                                   size:sizeof(*self->_video)];
    self->_audio = (int16_t *)[self allocateOutputCount:self->_audioCapacity
                                                   size:sizeof(*self->_audio)];
    if (self->_video == NULL || self->_audio == NULL) {
      [self stopWithCompletion:^{
        [self deliverOpenCompletion:completion success:NO
                              error:lf_session_error(
                                        LFHostSessionErrorOutputAllocation,
                                        @"The session output buffers could not be allocated.",
                                        nil, nil)];
      }];
      return;
    }
    LF_HOST_SESSION_OBSERVE(self, LFHostSessionEventOutputBuffersAllocated, nil,
                            nil, 0U, 0U);
    @synchronized(self) {
      self->_opening = NO;
      self->_opened = YES;
    }
    self->_clockOrigin = [self currentTime];
    self->_nextDeadlineIndex = 1U;
    const LFHostAdvanceOutcome outcome = [self advanceOne];
    if (outcome != LFHostAdvanceContinued) {
      NSError *error = lf_session_advance_end_error(
          outcome, @"The first profile interval failed.");
      [self stopWithCompletion:^{
        [self deliverOpenCompletion:completion success:NO error:error];
      }];
      return;
    }
    [self deliverOpenCompletion:completion success:YES error:nil];
  });
}

- (void)openContentAtPath:(NSString *)path completion:(LFHostCompletion)completion {
  [self openContentAtPath:path
      selectProfileFromContent:NO
                   completion:completion];
}

- (void)openSelectedContentAtPath:(NSString *)path
                     genesisSRAM:(BOOL)genesisSRAM
                       completion:(LFHostCompletion)completion {
  [self openSelectedContentAtPath:path
                      genesisSRAM:genesisSRAM
            expectedContentDigest:nil
         expectedConfigurationID:nil
                       completion:completion];
}

- (void)openSelectedContentAtPath:(NSString *)path
                     genesisSRAM:(BOOL)genesisSRAM
           expectedContentDigest:(NSString *)expectedContentDigest
        expectedConfigurationID:(NSString *)expectedConfigurationID
                       completion:(LFHostCompletion)completion {
  if ((expectedContentDigest != nil && expectedContentDigest.length != 64U) ||
      (expectedConfigurationID != nil &&
       expectedConfigurationID.length == 0U)) {
    [self deliverOpenCompletion:completion
                        success:NO
                          error:lf_session_error(
                                    LFHostSessionErrorInvalidRequest,
                                    @"The selected content could not be reopened.",
                                    nil, nil)];
    return;
  }
#if defined(LF_HOST_CORE_WAVE)
  const BOOL genesisExtension =
      lf_path_has_suffix(path, @"md") || lf_path_has_suffix(path, @"gen") ||
      lf_path_has_suffix(path, @"bin");
  if (genesisSRAM && !genesisExtension) {
    [self deliverOpenCompletion:completion
                        success:NO
                          error:lf_session_error(
                                    LFHostSessionErrorInvalidRequest,
                                    @"The Genesis SRAM choice requires Genesis content.",
                                    nil, nil)];
    return;
  }
#else
  if (genesisSRAM) {
    [self deliverOpenCompletion:completion
                        success:NO
                          error:lf_session_error(
                                    LFHostSessionErrorInvalidRequest,
                                    @"The selected content could not be opened.",
                                    nil, nil)];
    return;
  }
#endif
#if defined(LF_HOST_DUAL_PROFILE)
  [self openContentAtPath:path
      selectProfileFromContent:YES
                 genesisSRAM:genesisSRAM
       expectedContentDigest:expectedContentDigest
    expectedConfigurationID:expectedConfigurationID
                   completion:completion];
#else
  [self openContentAtPath:path
      selectProfileFromContent:NO
                 genesisSRAM:NO
       expectedContentDigest:expectedContentDigest
    expectedConfigurationID:expectedConfigurationID
                   completion:completion];
#endif
}

- (void)openSelectedContentAtPath:(NSString *)path
                       completion:(LFHostCompletion)completion {
  [self openSelectedContentAtPath:path genesisSRAM:NO completion:completion];
}

#if defined(LF_HOST_COLECOLOCO)
- (void)openColecoVisionBundleAtPath:(NSString *)path
                         bundleBytes:(NSData *)bundleBytes
                          completion:(LFHostCompletion)completion {
  if (!lf_path_has_suffix(path, @"col") ||
      !LFHostColecoVisionBundleIsValid(bundleBytes)) {
    [self deliverOpenCompletion:completion
                        success:NO
                          error:lf_session_error(
                                    LFHostSessionErrorColecoCartridgeExtent,
                                    @"The selected ColecoVision cartridge is not a complete CVB1 bundle.",
                                    nil, nil)];
    return;
  }
  [self openContentAtPath:path
      selectProfileFromContent:YES
                   genesisSRAM:NO
          expectedContentDigest:nil
       expectedConfigurationID:nil
               preloadedContent:bundleBytes
                     completion:completion];
}
#endif

- (void)startSteadyUpdatesWithCompletion:(LFHostCompletion)completion {
  dispatch_async(_queue, ^{
    BOOL started = NO;
    @synchronized(self) {
      started = self->_opened && !self->_stopping && self->_timer == nil;
    }
    if (started) {
      started = [self startTimer];
    }
    if (started) {
      [self deliverOpenCompletion:completion success:YES error:nil];
      return;
    }
    [self stopWithCompletion:^{
      [self deliverOpenCompletion:completion success:NO
                            error:lf_session_error(
                                      LFHostSessionErrorScheduler,
                                      @"The profile scheduler could not start.",
                                      nil, nil)];
    }];
  });
}

- (BOOL)setSteadyUpdateFailureHandler:
    (LFHostSteadyUpdateFailureHandler)handler {
  if (handler == nil) {
    return NO;
  }
  @synchronized(self) {
    if (_stopping || _stopQueued || _stopFinished || _timerStarted ||
        _steadyUpdateFailureHandler != nil ||
        _steadyUpdateFailureDelivered) {
      return NO;
    }
    _steadyUpdateFailureHandler = [handler copy];
  }
  return YES;
}

- (void)setSteadyUpdatesPaused:(BOOL)paused
                    completion:(LFHostCompletion)completion {
  dispatch_async(_queue, ^{
    BOOL schedulerActive = NO;
    BOOL currentlyPaused = NO;
    @synchronized(self) {
      schedulerActive = self->_opened && self->_timerStarted &&
                        !self->_stopping;
      currentlyPaused = self->_paused;
    }
    if (!schedulerActive) {
      [self deliverOpenCompletion:completion
                          success:NO
                            error:lf_session_error(
                                      LFHostSessionErrorScheduler,
                                      @"The profile scheduler is not running.",
                                      nil, nil)];
      return;
    }
    if (currentlyPaused == paused) {
      [self deliverOpenCompletion:completion success:YES error:nil];
      return;
    }
    if (paused) {
      if (self->_audioOutput != nil &&
          ![self->_audioOutput pausePlayback]) {
        NSError *error = lf_session_error(
            LFHostSessionErrorScheduler,
            @"Native audio could not pause; guest updates have stopped.",
            nil, nil);
        [self stopWithCompletion:^{
          [self deliverOpenCompletion:completion success:NO error:error];
        }];
        return;
      }
      @synchronized(self) {
        self->_paused = YES;
      }
      if (self->_timer != nil) {
        dispatch_source_set_timer(self->_timer, DISPATCH_TIME_FOREVER,
                                  0U, 0U);
      }
#if defined(LF_HOST_SESSION_TESTING)
      self->_testScheduledDeadline = 0U;
#endif
      [self deliverOpenCompletion:completion success:YES error:nil];
      return;
    }

    NSError *audioError = nil;
    if (self->_audioOutput != nil &&
        ![self->_audioOutput resumePlayback:&audioError]) {
      NSError *error = lf_session_error(
          LFHostSessionErrorScheduler,
          @"Native audio could not resume; guest updates have stopped.",
          nil, audioError);
      [self stopWithCompletion:^{
        [self deliverOpenCompletion:completion success:NO error:error];
      }];
      return;
    }
    self->_clockOrigin = [self currentTime];
    self->_nextDeadlineIndex = 1U;
    @synchronized(self) {
      self->_paused = NO;
    }
    if (![self scheduleNextDeadline]) {
      NSError *error = lf_session_error(
          LFHostSessionErrorScheduler,
          @"The profile scheduler could not resume.", nil, nil);
      [self stopWithCompletion:^{
        [self deliverOpenCompletion:completion success:NO error:error];
      }];
      return;
    }
    [self deliverOpenCompletion:completion success:YES error:nil];
  });
}

- (void)stopWithCompletion:(LFHostStopCompletion)completion {
  dispatch_source_t timer = nil;
  BOOL enqueueStop = NO;
  BOOL finishImmediately = NO;
  @synchronized(self) {
    _stopping = YES;
    _latestFrame = nil;
    _consoleSelectPulsePending = NO;
    _timerStarted = NO;
#if defined(LF_HOST_SESSION_TESTING)
    _testScheduledDeadline = 0U;
#endif
    if (_stopFinished) {
      finishImmediately = completion != nil;
    } else if (completion != nil) {
      [_stopCompletions addObject:[completion copy]];
    }
    if (!_stopQueued && !_stopFinished) {
      _stopQueued = YES;
      enqueueStop = YES;
    }
    timer = _timer;
  }
  [_audioOutput disarm];
  if (timer != nil) {
    dispatch_source_cancel(timer);
  }
  if (finishImmediately) {
    dispatch_async(_callbackQueue, completion);
  }
  if (!enqueueStop) {
    return;
  }
  dispatch_async(_queue, ^{
    if (self->_audioOutput != nil) {
      (void)[self->_audioOutput stop];
    }
    if (self->_instance != NULL) {
      [self saveBatteryMediaBeforeDestroy];
      (void)lf_destroy(&self->_instance);
      LF_HOST_SESSION_OBSERVE(self, LFHostSessionEventInstanceDestroyed, nil,
                              nil, 0U, 0U);
    }
    free(self->_video);
    self->_video = NULL;
    free(self->_audio);
    self->_audio = NULL;
    LF_HOST_SESSION_OBSERVE(self, LFHostSessionEventOutputBuffersReleased, nil,
                            nil, 0U, 0U);
#if defined(LF_HOST_SESSION_TESTING)
    @synchronized(self) {
      self->_testingProfileMutation = nil;
      self->_testingResultMutation = nil;
      self->_testingRequestMutation = nil;
      self->_testingVideoMutation = nil;
    }
#endif
    self->_videoBytes = 0U;
    self->_videoStrideBytes = 0U;
    self->_audioCapacity = 0U;
    NSArray<LFHostStopCompletion> *completions = nil;
    @synchronized(self) {
      self->_opened = NO;
      self->_stopFinished = YES;
      completions = [self->_stopCompletions copy];
      [self->_stopCompletions removeAllObjects];
    }
    dispatch_async(self->_callbackQueue, ^{
      for (LFHostStopCompletion stopCompletion in completions) {
        stopCompletion();
      }
    });
  });
}
@end
