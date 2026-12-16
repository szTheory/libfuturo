/* SPDX-License-Identifier: MIT */
#import "LFHost.h"
#import "LFHostSessionTesting.h"
#import "LFHostVideoProbe.h"
#import "LFHostVideoRecorder.h"

#include <libfuturo/libfuturo.h>

#include <errno.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>

enum {
  kColecoWidth = 256,
  kColecoHeight = 192,
  kColecoRGBBytes = kColecoWidth * kColecoHeight * 3,
  kColecoRGBABytes = kColecoWidth * kColecoHeight * 4,
  kColecoAudioCapacity = 2048,
};

@interface LFColecoObservedField : NSObject
@property(nonatomic, strong) LFHostFrame *frame;
@property(nonatomic, copy, nullable) NSData *audio;
@property(nonatomic) NSUInteger audioCapacity;
@property(nonatomic) uint32_t inputButtons;
@end

@implementation LFColecoObservedField
@end

@interface LFColecoOfferEvidence : NSObject
@property(nonatomic) NSUInteger frames;
@property(nonatomic) NSUInteger audioFrames;
@end

@implementation LFColecoOfferEvidence
@end

@interface LFColecoRecorderSlot : NSObject
@property(nonatomic, strong, nullable) LFHostVideoRecorder *recorder;
@end

@implementation LFColecoRecorderSlot
@end

typedef struct {
  lf_instance *instance;
  NSUInteger fields;
} LFColecoPublicOracle;

static BOOL lf_cv_wait(BOOL (^predicate)(void), NSTimeInterval seconds) {
  NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:seconds];
  while (!predicate()) {
    if (deadline.timeIntervalSinceNow <= 0.0) {
      return NO;
    }
    (void)[[NSRunLoop currentRunLoop]
        runMode:NSDefaultRunLoopMode
        beforeDate:[NSDate dateWithTimeIntervalSinceNow:0.005]];
  }
  return YES;
}

static BOOL lf_cv_mkdir(NSString *path) {
  return [NSFileManager.defaultManager
      createDirectoryAtPath:path
      withIntermediateDirectories:NO
                       attributes:@{NSFilePosixPermissions : @0700}
                            error:nil];
}

static BOOL lf_cv_write(NSString *path, const void *bytes, NSUInteger length) {
  NSData *data = [NSData dataWithBytes:bytes length:length];
  return [data writeToFile:path options:NSDataWritingAtomic error:nil] &&
      chmod(path.fileSystemRepresentation, (mode_t)0600) == 0;
}

static BOOL lf_cv_open_public_oracle(NSData *bundle,
                                    LFColecoPublicOracle *oracle) {
  memset(oracle, 0, sizeof(*oracle));
  if (lf_create("colecoloco-ntsc-v1", NULL, &oracle->instance) != LF_OK ||
      oracle->instance == NULL) {
    return NO;
  }
  lf_load_request request = {
      .struct_size = sizeof(request),
      .content_data = bundle.bytes,
      .content_size_bytes = bundle.length,
  };
  lf_load_result result = {.struct_size = sizeof(result)};
  if (lf_load(oracle->instance, &request, &result) != LF_OK ||
      result.loaded != 1U || result.content_size_bytes != bundle.length) {
    (void)lf_destroy(&oracle->instance);
    return NO;
  }
  return YES;
}

static BOOL lf_cv_public_advance(LFColecoPublicOracle *oracle,
                                 uint32_t buttons, NSData **rgb,
                                 NSData **pcm, NSUInteger *sampleCount) {
  if (oracle == NULL || oracle->instance == NULL || rgb == NULL ||
      pcm == NULL || sampleCount == NULL) {
    return NO;
  }
  NSMutableData *video = [NSMutableData dataWithLength:kColecoRGBBytes];
  NSMutableData *audio = [NSMutableData
      dataWithLength:kColecoAudioCapacity * sizeof(int16_t)];
  if (video == nil || audio == nil) {
    return NO;
  }
  const lf_input input = {.struct_size = sizeof(input), .buttons = buttons};
  if (lf_set_input(oracle->instance, &input) != LF_OK) {
    return NO;
  }
  lf_run_request request = {
      .struct_size = sizeof(request),
      .work_units = 1U,
      .video_data = video.mutableBytes,
      .video_capacity_bytes = video.length,
      .video_stride_bytes = kColecoWidth * 3U,
      .audio_data = audio.mutableBytes,
      .audio_capacity_samples = kColecoAudioCapacity,
  };
  lf_run_result result = {.struct_size = sizeof(result)};
  if (lf_advance(oracle->instance, &request, &result) != LF_OK ||
      result.actual_units != 1U || result.cumulative_units != oracle->fields + 1U ||
      result.sampled_buttons != buttons || result.video_valid != 1U ||
      result.audio_valid != 1U || result.video_width != kColecoWidth ||
      result.video_height != kColecoHeight || result.audio_produced_samples == 0U ||
      result.audio_produced_samples > kColecoAudioCapacity) {
    return NO;
  }
  ++oracle->fields;
  *rgb = [video copy];
  *pcm = [NSData dataWithBytes:audio.bytes
                        length:result.audio_produced_samples * sizeof(int16_t)];
  *sampleCount = result.audio_produced_samples;
  return *rgb != nil && *pcm != nil;
}

static LFHostSession *lf_cv_new_session(
    LFColecoRecorderSlot *recorderSlot,
    NSMutableArray<LFColecoObservedField *> *observations,
    LFColecoOfferEvidence *evidence) {
  LFColecoRecorderSlot *slot = recorderSlot;
  NSMutableArray<LFColecoObservedField *> *output = observations;
  return [[LFHostSession alloc]
      initWithFrameHandler:^(LFHostFrame *frame) { (void)frame; }
                callbackQueue:dispatch_get_main_queue()
                        clock:nil
                     observer:^(LFHostSessionEvent event, LFHostFrame *frame,
                                NSData *audioSamples,
                                NSUInteger audioCapacitySamples,
                                uint32_t inputButtons) {
        if (event != LFHostSessionEventAdvanceFinished || frame == nil) {
          return;
        }
        LFColecoObservedField *field = [[LFColecoObservedField alloc] init];
        field.frame = frame;
        field.audio = audioSamples;
        field.audioCapacity = audioCapacitySamples;
        field.inputButtons = inputButtons;
        @synchronized(output) {
          [output addObject:field];
        }
        LFHostVideoRecorder *recorder = slot.recorder;
        if (recorder.snapshot.state == LFHostVideoRecordingStateRecording) {
          [recorder appendFrame:frame
                   audioSamples:audioSamples
          audioCapacitySamples:audioCapacitySamples];
          @synchronized(evidence) {
            ++evidence.frames;
            if (frame.audioProducedSamples > 0U) {
              evidence.audioFrames += frame.audioProducedSamples;
            }
          }
        }
      }];
}

static LFColecoObservedField *lf_cv_last_observation(
    NSMutableArray<LFColecoObservedField *> *observations,
    NSUInteger expectedCount) {
  @synchronized(observations) {
    if (observations.count != expectedCount || observations.count == 0U) {
      return nil;
    }
    return observations.lastObject;
  }
}

static BOOL lf_cv_rgba_matches_rgb(NSData *rgb, NSData *rgba) {
  if (rgb.length != kColecoRGBBytes || rgba.length != kColecoRGBABytes) {
    return NO;
  }
  const uint8_t *source = rgb.bytes;
  const uint8_t *display = rgba.bytes;
  for (NSUInteger pixel = 0U; pixel < kColecoWidth * kColecoHeight; ++pixel) {
    const NSUInteger sourceOffset = pixel * 3U;
    const NSUInteger displayOffset = pixel * 4U;
    if (display[displayOffset] != source[sourceOffset] ||
        display[displayOffset + 1U] != source[sourceOffset + 1U] ||
        display[displayOffset + 2U] != source[sourceOffset + 2U] ||
        display[displayOffset + 3U] != UINT8_MAX) {
      return NO;
    }
  }
  return YES;
}

static BOOL lf_cv_compare_observation(
    LFColecoObservedField *field, NSData *expectedRGB, NSData *expectedPCM,
    NSUInteger expectedSequence, uint64_t expectedGeneration,
    uint32_t expectedButtons) {
  return field != nil && field.frame.generation == expectedGeneration &&
      field.frame.sequence == expectedSequence &&
      field.inputButtons == expectedButtons &&
      field.frame.audioProducedSamples * sizeof(int16_t) == expectedPCM.length &&
      [field.frame.rawIndices isEqualToData:expectedRGB] &&
      [field.audio isEqualToData:expectedPCM] &&
      field.frame.displaySurface.width == kColecoWidth &&
      field.frame.displaySurface.height == kColecoHeight &&
      lf_cv_rgba_matches_rgb(expectedRGB, field.frame.displaySurface.rgbaBytes);
}

static BOOL lf_cv_wait_for_recording(LFHostVideoRecorder *recorder,
                                     LFColecoOfferEvidence *evidence,
                                     NSUInteger expectedFrames,
                                     NSUInteger expectedAudioFrames,
                                     NSTimeInterval seconds) {
  return lf_cv_wait(^BOOL {
    LFHostVideoRecorderSnapshot *snapshot = recorder.snapshot;
    NSUInteger offeredFrames = 0U;
    NSUInteger offeredAudioFrames = 0U;
    @synchronized(evidence) {
      offeredFrames = evidence.frames;
      offeredAudioFrames = evidence.audioFrames;
    }
    return snapshot.state == LFHostVideoRecordingStateRecording &&
        snapshot.firstSampleAccepted && snapshot.droppedFrames == 0U &&
        snapshot.droppedAudioPackets == 0U &&
        offeredAudioFrames >= expectedAudioFrames &&
        snapshot.elapsedFrames >= expectedAudioFrames &&
        offeredFrames >= expectedFrames;
  }, seconds);
}

static BOOL lf_cv_rejected_preflight(
    NSData *firmware, NSString *cartPath,
    LFHostColecoVisionReplacementHandler spy, NSUInteger *callbackCount,
    NSInteger expectedCode) {
  const NSUInteger previousCallbackCount = *callbackCount;
  NSData *prepared = nil;
  NSError *error = nil;
  const BOOL accepted = LFHostApplicationPreflightColecoVisionOpen(
      firmware, cartPath, spy, &prepared, &error);
  return !accepted && prepared == nil && error != nil &&
      [error.domain isEqualToString:LFHostSessionErrorDomain] &&
      error.code == expectedCode && *callbackCount == previousCallbackCount;
}

static BOOL lf_cv_stop_session(LFHostSession *session,
                               NSTimeInterval timeout) {
  if (session == nil) {
    return YES;
  }
  __block BOOL stopped = NO;
  [session stopWithCompletion:^{ stopped = YES; }];
  return lf_cv_wait(^BOOL { return stopped; }, timeout);
}

static BOOL lf_cv_advance_manually(LFHostSession *session,
                                   NSTimeInterval timeout) {
  __block BOOL completed = NO;
  __block BOOL advanced = NO;
  __block lf_status inputStatus = LF_INVALID_ARGUMENT;
  __block lf_status advanceStatus = LF_INVALID_ARGUMENT;
  [session attemptAdvanceForTestingWithRequestMutation:nil
      completion:^(BOOL didAdvance, lf_status didSetInput,
                   lf_status didAdvanceStatus, lf_run_result result,
                   uint32_t sampledButtons, BOOL selectPending) {
        (void)result;
        (void)sampledButtons;
        (void)selectPending;
        advanced = didAdvance;
        inputStatus = didSetInput;
        advanceStatus = didAdvanceStatus;
        completed = YES;
      }];
  return lf_cv_wait(^BOOL { return completed; }, timeout) && advanced &&
      inputStatus == LF_OK && advanceStatus == LF_OK;
}

int LFHostRunColecoVisionAdmissionTest(NSString *firmwarePath,
                                       NSString *cartPath) {
  NSString *failure = nil;
  NSString *root = nil;
  NSString *recordingDirectory = nil;
  NSString *missingFirmwarePath = nil;
  NSString *missingCartPath = nil;
  NSString *shortFirmwarePath = nil;
  NSString *shortCartPath = nil;
  NSData *firmware = nil;
  NSData *bundle = nil;
  NSData *shortFirmware = nil;
  NSError *error = nil;
  NSError *readError = nil;
  NSData *expectedRGB = nil;
  NSData *expectedPCM = nil;
  NSUInteger expectedSamples = 0U;
  LFHostSession *session = nil;
  __block LFHostSession *replacementSession = nil;
  LFHostVideoRecorder *recorder = nil;
  LFColecoRecorderSlot *recorderSlot = [[LFColecoRecorderSlot alloc] init];
  NSMutableArray<LFColecoObservedField *> *observations =
      [[NSMutableArray alloc] init];
  LFColecoOfferEvidence *offerEvidence = [[LFColecoOfferEvidence alloc] init];
  __block NSUInteger callbackCount = 0U;
  __block NSData *callbackBundle = nil;
  __block BOOL recorderTerminalSeen = NO;
  __block LFHostVideoRecordingStopReason terminalReason =
      LFHostVideoRecordingStopReasonNone;
  __block NSURL *terminalURL = nil;
  __block NSError *terminalError = nil;
  __block BOOL recorderStopCompleted = NO;
  __block BOOL oldSessionStopped = NO;
  __block BOOL replacementOpenCompleted = NO;
  __block BOOL replacementOpenSucceeded = NO;
  __block NSError *replacementOpenError = nil;
  LFColecoPublicOracle oracle = {0};
  NSUInteger oldGeneration = 0U;
  NSUInteger expectedSequence = 0U;
  NSUInteger recordedFrames = 0U;
  NSUInteger recordedAudioFrames = 0U;
  BOOL passed = YES;

#define LF_CV_REQUIRE(condition, message)                                    \
  if (!(condition)) {                                                       \
    failure = (message);                                                   \
    passed = NO;                                                            \
    break;                                                                  \
  }

  while (YES) {

  LF_CV_REQUIRE(firmwarePath.length > 0U && cartPath.length > 0U,
                @"fixture paths are missing");
  root = [NSTemporaryDirectory()
      stringByAppendingPathComponent:
          [NSString stringWithFormat:@"lf-coleco-admission-%@",
                                     NSUUID.UUID.UUIDString]];
  LF_CV_REQUIRE(lf_cv_mkdir(root), @"temporary root creation");
  recordingDirectory = [root stringByAppendingPathComponent:@"recordings"];
  LF_CV_REQUIRE(lf_cv_mkdir(recordingDirectory),
                @"recording directory creation");

  firmware = LFHostReadColecoVisionFirmwareAtPath(firmwarePath, &readError);
  LF_CV_REQUIRE(firmware.length == 8192U && readError == nil,
                @"read valid firmware fixture");
  error = nil;
  LF_CV_REQUIRE(LFHostApplicationPreflightColecoVisionOpen(
                    firmware, cartPath, nil, &bundle, &error) &&
                    error == nil && LFHostColecoVisionBundleIsValid(bundle),
                @"prepare initial valid application bundle");

  shortFirmwarePath = [root stringByAppendingPathComponent:@"short-firmware.bin"];
  shortCartPath = [root stringByAppendingPathComponent:@"short-cart.col"];
  missingFirmwarePath =
      [root stringByAppendingPathComponent:@"unreadable-firmware.bin"];
  missingCartPath = [root stringByAppendingPathComponent:@"unreadable-cart.col"];
  const uint8_t shortBytes[] = {0x43U, 0x56U, 0x01U};
  LF_CV_REQUIRE(lf_cv_write(shortFirmwarePath, shortBytes, sizeof(shortBytes)) &&
                    lf_cv_write(shortCartPath, shortBytes, sizeof(shortBytes)),
                @"write wrong-extent media cases");

  session = lf_cv_new_session(recorderSlot, observations, offerEvidence);
  LF_CV_REQUIRE(session != nil &&
                    [session enableManualTimerDeliveryForTesting],
                @"construct manually driven active session");
  __block BOOL initialOpenCompleted = NO;
  __block BOOL initialOpenSucceeded = NO;
  [session openColecoVisionBundleAtPath:cartPath
                            bundleBytes:bundle
                             completion:^(BOOL opened, NSError *openError) {
        initialOpenSucceeded = opened;
        initialOpenCompleted = YES;
        (void)openError;
      }];
  LF_CV_REQUIRE(lf_cv_wait(^BOOL { return initialOpenCompleted; }, 5.0) &&
                    initialOpenSucceeded && session.isOpened,
                @"open initial real ColecoVision session");

  LF_CV_REQUIRE(lf_cv_open_public_oracle(bundle, &oracle),
                @"load independent public-consumer oracle");
  LF_CV_REQUIRE(lf_cv_public_advance(&oracle, 0U, &expectedRGB, &expectedPCM,
                                    &expectedSamples),
                @"run public-consumer startup field");
  expectedSequence = 1U;
  oldGeneration = (NSUInteger)[observations.lastObject.frame generation];
  LF_CV_REQUIRE(lf_cv_compare_observation(
                    lf_cv_last_observation(observations, 1U), expectedRGB,
                    expectedPCM, expectedSequence, oldGeneration, 0U),
                @"startup guest RGB24 and PCM match public consumer");

  LFHostVideoRecorderConfiguration *configuration =
      [[LFHostVideoRecorderConfiguration alloc] init];
  configuration.width = kColecoWidth;
  configuration.height = kColecoHeight;
  configuration.channelCount = 1U;
  configuration.profileKind = LFHostProfileKindColecoVision;
  configuration.destinationDirectoryURL =
      [NSURL fileURLWithPath:recordingDirectory isDirectory:YES];
  configuration.profileToken = @"colecoloco-ntsc-v1";
  error = nil;
  recorder = [[LFHostVideoRecorder alloc]
      initWithConfiguration:configuration error:&error];
  LF_CV_REQUIRE(recorder != nil && error == nil,
                @"construct real host video recorder");
  recorderSlot.recorder = recorder;
  [recorder setTerminalHandler:^(
                LFHostVideoRecordingStopReason reason, NSURL *fileURL,
                NSError *terminal) {
        recorderTerminalSeen = YES;
        terminalReason = reason;
        terminalURL = fileURL;
        terminalError = terminal;
      }];
  __block BOOL recorderStartCompleted = NO;
  __block BOOL recorderStartSucceeded = NO;
  [recorder startRecordingWithCompletion:^(BOOL started, NSError *startError) {
        recorderStartSucceeded = started;
        recorderStartCompleted = YES;
        (void)startError;
      }];
  LF_CV_REQUIRE(lf_cv_wait(^BOOL { return recorderStartCompleted; }, 5.0) &&
                    recorderStartSucceeded &&
                    recorder.snapshot.state ==
                        LFHostVideoRecordingStateRecording,
                @"start real video recorder");

  __block BOOL steadyStarted = NO;
  __block BOOL steadyStartCompleted = NO;
  [session startSteadyUpdatesWithCompletion:^(BOOL started, NSError *startError) {
        steadyStarted = started;
        steadyStartCompleted = YES;
        (void)startError;
      }];
  LF_CV_REQUIRE(lf_cv_wait(^BOOL { return steadyStartCompleted; }, 5.0) &&
                    steadyStarted,
                @"start session guest scheduler");

  /* One accepted field establishes that the running generation and recorder
     are live immediately before the application rejects selected media. */
  expectedRGB = nil;
  expectedPCM = nil;
  LF_CV_REQUIRE(lf_cv_public_advance(&oracle, 0U, &expectedRGB, &expectedPCM,
                                    &expectedSamples),
                @"run preflight-control field");
  [session setInputButtons:0U];
  LF_CV_REQUIRE(lf_cv_advance_manually(session, 5.0),
                @"deliver preflight-control field");
  ++expectedSequence;
  recordedAudioFrames += expectedSamples;
  ++recordedFrames;
  LF_CV_REQUIRE(lf_cv_compare_observation(
                    lf_cv_last_observation(observations, expectedSequence),
                    expectedRGB, expectedPCM, expectedSequence, oldGeneration,
                    0U),
                @"active session advances before invalid opens");
  LF_CV_REQUIRE(lf_cv_wait_for_recording(recorder, offerEvidence, recordedFrames,
                                        recordedAudioFrames, 4.0),
                @"recorder accepts preflight-control RGB and PCM");

  LFHostColecoVisionReplacementHandler spy = ^(NSData *candidateBundle) {
    ++callbackCount;
    callbackBundle = [candidateBundle copy];
  };
  NSData *notPrepared = nil;
  error = nil;
  LF_CV_REQUIRE(lf_cv_rejected_preflight(
                    nil, cartPath, spy, &callbackCount,
                    LFHostSessionErrorColecoFirmwareMissing),
                @"missing firmware must not reach replacement callback");
  LF_CV_REQUIRE(callbackCount == 0U && callbackBundle == nil,
                @"spy callback remains unused for missing firmware");

  readError = nil;
  NSData *unreadableFirmware =
      LFHostReadColecoVisionFirmwareAtPath(missingFirmwarePath, &readError);
  LF_CV_REQUIRE(unreadableFirmware == nil && readError != nil,
                @"unreadable firmware path is refused before preflight");
  LF_CV_REQUIRE(lf_cv_rejected_preflight(
                    unreadableFirmware, cartPath, spy, &callbackCount,
                    LFHostSessionErrorColecoFirmwareMissing),
                @"unreadable firmware must not reach replacement callback");

  shortFirmware = [NSData dataWithBytes:shortBytes length:sizeof(shortBytes)];
  LF_CV_REQUIRE(lf_cv_rejected_preflight(
                    shortFirmware, cartPath, spy, &callbackCount,
                    LFHostSessionErrorColecoFirmwareExtent),
                @"wrong-size firmware must not reach replacement callback");
  readError = nil;
  LF_CV_REQUIRE(LFHostReadColecoVisionFirmwareAtPath(shortFirmwarePath,
                                                     &readError) == nil &&
                    readError.code == LFHostSessionErrorColecoFirmwareExtent,
                @"firmware reader rejects wrong extent");

  LF_CV_REQUIRE(lf_cv_rejected_preflight(
                    firmware, missingCartPath, spy, &callbackCount,
                    LFHostSessionErrorReader),
                @"unreadable cartridge must not reach replacement callback");
  LF_CV_REQUIRE(lf_cv_rejected_preflight(
                    firmware, shortCartPath, spy, &callbackCount,
                    LFHostSessionErrorColecoCartridgeExtent),
                @"wrong-size cartridge must not reach replacement callback");

  /* The native panel returns before calling the preflight seam when the user
     cancels. Model that no-selection path as no call, then prove the same
     active generation and recording continue to accept a complete field. */
  LF_CV_REQUIRE(callbackCount == 0U && callbackBundle == nil &&
                    session.isOpened &&
                    recorder.snapshot.state ==
                        LFHostVideoRecordingStateRecording,
                @"cancelled selection leaves active session and recorder alone");

  const uint32_t continuingInputs[] = {1U, 0x80U, 0x81U, 0U, 0x80U};
  for (NSUInteger index = 0U;
       index < sizeof(continuingInputs) / sizeof(continuingInputs[0]);
       ++index) {
    const uint32_t buttons = continuingInputs[index];
    expectedRGB = nil;
    expectedPCM = nil;
    LF_CV_REQUIRE(lf_cv_public_advance(&oracle, buttons, &expectedRGB,
                                      &expectedPCM, &expectedSamples),
                  @"run guest input field after rejected selection");
    [session setInputButtons:buttons];
    LF_CV_REQUIRE(lf_cv_advance_manually(session, 5.0),
                  @"deliver guest input field after rejected selection");
    ++expectedSequence;
    recordedAudioFrames += expectedSamples;
    ++recordedFrames;
    LF_CV_REQUIRE(lf_cv_compare_observation(
                      lf_cv_last_observation(observations, expectedSequence),
                      expectedRGB, expectedPCM, expectedSequence, oldGeneration,
                      buttons),
                  @"post-rejection guest RGB24 and PCM match exactly");
    LF_CV_REQUIRE(lf_cv_wait_for_recording(
                      recorder, offerEvidence, recordedFrames,
                      recordedAudioFrames, 4.0),
                  @"recorder continues accepting RGB and PCM after rejection");
    if (!passed) {
      break;
    }
  }
  if (!passed) {
    break;
  }

  /* A valid app preflight invokes exactly one replacement callback. Mirror
     the production ordering: finish the recording, retire the old session,
     then open the prepared immutable bundle in a fresh session. */
  notPrepared = nil;
  error = nil;
  const BOOL validPrepared = LFHostApplicationPreflightColecoVisionOpen(
      firmware, cartPath,
      ^(NSData *candidateBundle) {
        ++callbackCount;
        callbackBundle = [candidateBundle copy];
        [recorder stopWithReason:LFHostVideoRecordingStopReasonReplacement
                      completion:^{
          recorderStopCompleted = YES;
          if (!recorderTerminalSeen ||
              terminalReason != LFHostVideoRecordingStopReasonReplacement ||
              terminalError != nil || terminalURL == nil) {
            return;
          }
          [session stopWithCompletion:^{
            oldSessionStopped = YES;
            replacementSession = lf_cv_new_session(
                recorderSlot, observations, offerEvidence);
            if (replacementSession == nil ||
                ![replacementSession enableManualTimerDeliveryForTesting]) {
              replacementOpenCompleted = YES;
              return;
            }
            [replacementSession
                openColecoVisionBundleAtPath:cartPath
                                 bundleBytes:candidateBundle
                                  completion:^(BOOL opened,
                                               NSError *openError) {
              replacementOpenSucceeded = opened;
              replacementOpenError = openError;
              replacementOpenCompleted = YES;
            }];
          }];
        }];
      }, &notPrepared, &error);
  LF_CV_REQUIRE(validPrepared && error == nil &&
                    LFHostColecoVisionBundleIsValid(notPrepared) &&
                    callbackCount == 1U &&
                    [callbackBundle isEqualToData:notPrepared],
                @"valid application preflight invokes one prepared callback");
  LF_CV_REQUIRE(lf_cv_wait(^BOOL {
                    return replacementOpenCompleted ||
                        (recorderStopCompleted &&
                         (!recorderTerminalSeen ||
                          terminalReason !=
                              LFHostVideoRecordingStopReasonReplacement ||
                          terminalError != nil || terminalURL == nil));
                  }, 10.0) &&
                    recorderTerminalSeen && oldSessionStopped &&
                    replacementOpenCompleted && replacementOpenSucceeded &&
                    replacementSession.isOpened &&
                    replacementOpenError == nil,
                @"replacement waits for orderly recorder finalization");
  LF_CV_REQUIRE(recorder.snapshot.state == LFHostVideoRecordingStateFinished &&
                    recorder.snapshot.terminalReason ==
                        LFHostVideoRecordingStopReasonReplacement &&
                    recorder.snapshot.fileURL != nil &&
                    [[NSFileManager defaultManager]
                        fileExistsAtPath:recorder.snapshot.fileURL.path],
                @"replacement recording published exactly once");

  LFHostVideoProbeExpectation probeExpectation =
      LFHostVideoProbeDefaultExpectation();
  probeExpectation.width = kColecoWidth;
  probeExpectation.height = kColecoHeight;
  probeExpectation.expectedChannels = 1U;
  LFHostVideoProbeResult probeResult = {0};
  NSError *probeError = nil;
  LF_CV_REQUIRE(LFHostVideoProbeFile(recorder.snapshot.fileURL,
                                    &probeExpectation, &probeResult,
                                    &probeError) &&
                    probeResult.videoTracks == 1U &&
                    probeResult.audioTracks == 1U && probeResult.frames > 0U &&
                    probeResult.samples > 0U,
                @"published recording contains independently decoded RGB and PCM");

  const NSUInteger replacementObservationCount = expectedSequence + 1U;
  LFColecoObservedField *replacementFirst =
      lf_cv_last_observation(observations, replacementObservationCount);
  LF_CV_REQUIRE(replacementFirst != nil &&
                    replacementFirst.frame.generation > oldGeneration &&
                    replacementFirst.frame.sequence == 1U,
                @"valid callback opens a fresh guest generation after finalize");
  passed = YES;
  break;
  }

  if (oracle.instance != NULL) {
    (void)lf_destroy(&oracle.instance);
  }
  if (recorder != nil &&
      recorder.snapshot.state != LFHostVideoRecordingStateFinished &&
      recorder.snapshot.state != LFHostVideoRecordingStateIdle) {
    __block BOOL cleanupStopped = NO;
    [recorder stopWithReason:LFHostVideoRecordingStopReasonQuit
                  completion:^{ cleanupStopped = YES; }];
    (void)lf_cv_wait(^BOOL {
      return cleanupStopped ||
          recorder.snapshot.state == LFHostVideoRecordingStateFinished;
    }, 5.0);
  }
  const BOOL oldStopped = lf_cv_stop_session(session, 4.0);
  const BOOL replacementStopped =
      lf_cv_stop_session(replacementSession, 4.0);
  if ((!oldStopped || !replacementStopped) && failure == nil) {
    failure = @"session cleanup completion";
    passed = NO;
  }
  if (root.length > 0U) {
    [[NSFileManager defaultManager] removeItemAtPath:root error:nil];
    if ([[NSFileManager defaultManager] fileExistsAtPath:root] &&
        failure == nil) {
      failure = @"temporary output cleanup";
      passed = NO;
    }
  }
  if (!passed) {
    (void)fprintf(stderr, "colecoloco_admission: %s failed\n",
                  failure.UTF8String != NULL ? failure.UTF8String : "unknown");
  } else {
    (void)fprintf(stdout,
                  "colecoloco_admission: invalid-preflight=preserved-active-session "
                  "guest-rgb24=exact guest-pcm=exact "
                  "recorder-replacement-finalize=pass result=pass\n");
  }
  return passed ? 0 : 1;

#undef LF_CV_REQUIRE
}
