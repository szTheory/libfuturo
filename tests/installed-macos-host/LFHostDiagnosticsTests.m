/* SPDX-License-Identifier: MIT */
#import "LFHostDiagnostics.h"
#import "LFHost.h"
#import "LFHostSessionTesting.h"

#import <Foundation/Foundation.h>
#import <ImageIO/ImageIO.h>

#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>

#if defined(LF_HOST_DIAGNOSTICS) && defined(LF_HOST_SESSION_TESTING)
/* The dual installed-test build declares the production diagnostics observer
   setter with the test observer block type it already has available. */
@interface LFHostSession (LFHostDiagnosticsTesting)
- (void)setDiagnosticsObserver:(LFHostSessionObserver)observer;
@end
#endif

static const char *gFailure = NULL;

#define LF_CHECK(condition, message)                                        \
  do {                                                                      \
    if (!(condition)) {                                                     \
      gFailure = message;                                                   \
      return NO;                                                            \
    }                                                                       \
  } while (0)

static NSString *lf_test_profile_identity(void) {
  return @"Experimental NES · nesturbator-ntsc-v1 · Nesturbator v0.1.20";
}

static NSString *lf_test_digest(void) {
  return @"0123456789abcdef0123456789abcdef"
         @"0123456789abcdef0123456789abcdef";
}

static NSInteger lf_test_mode(NSString *path) {
  struct stat info = {0};
  if (path.length == 0U ||
      lstat(path.fileSystemRepresentation, &info) != 0) {
    return -1;
  }
  return (NSInteger)(info.st_mode & (mode_t)0777);
}

static BOOL lf_test_exists(NSString *path) {
  return path.length > 0U &&
         access(path.fileSystemRepresentation, F_OK) == 0;
}

static NSString *lf_test_create_root(void) {
  NSString *root = [NSTemporaryDirectory()
      stringByAppendingPathComponent:
          [NSString stringWithFormat:@"lf-diagnostics-%@",
                                     NSUUID.UUID.UUIDString]];
  if (mkdir(root.fileSystemRepresentation, 0700) != 0) {
    return nil;
  }
  (void)chmod(root.fileSystemRepresentation, 0700);
  return root;
}

static LFHostDiagnostics *lf_test_writer(NSString *root, NSError **error) {
  return [[LFHostDiagnostics alloc]
      initWithRootURL:[NSURL fileURLWithPath:root isDirectory:YES]
           appVersion:@"0.1.0"
             buildRev:@"abcdef0"
      profileIdentity:lf_test_profile_identity()
          contentKind:@"user-selected"
        contentDigest:lf_test_digest()
   contentByteLength:4096U
                error:error];
}

static NSDictionary<NSString *, id> *lf_test_event(NSUInteger sequence,
                                                   NSString *type) {
  return @{
    @"event_seq" : @(sequence),
    @"event_type" : type,
    @"monotonic_ns" : @(sequence * 1000U + 1U),
    @"guest_advance_id" : @(sequence),
    @"guest_frame_sequence" : (id)[NSNull null],
    @"host_callback_id" : (id)[NSNull null],
  };
}

static NSData *lf_test_rgba(void) {
  /* 2x2 opaque RGBA. */
  const uint8_t pixels[16] = {
      255, 0, 0, 255, 0, 255, 0, 255, 0, 0, 255, 255, 255, 255, 255, 255};
  return [NSData dataWithBytes:pixels length:sizeof(pixels)];
}

static BOOL lf_test_png_dimensions(NSString *path, size_t *width,
                                   size_t *height) {
  CGImageSourceRef source = CGImageSourceCreateWithURL(
      (__bridge CFURLRef)[NSURL fileURLWithPath:path], NULL);
  if (source == NULL) {
    return NO;
  }
  CGImageRef image = CGImageSourceCreateImageAtIndex(source, 0U, NULL);
  CFRelease(source);
  if (image == NULL) {
    return NO;
  }
  if (width != NULL) {
    *width = CGImageGetWidth(image);
  }
  if (height != NULL) {
    *height = CGImageGetHeight(image);
  }
  CGImageRelease(image);
  return YES;
}

static NSDictionary<NSString *, id> *lf_test_json(NSString *path) {
  NSData *data = [NSData dataWithContentsOfFile:path];
  if (data == nil) {
    return nil;
  }
  id object = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
  return [object isKindOfClass:[NSDictionary class]] ? object : nil;
}

static BOOL lf_test_complete_with_frames(NSString *root) {
  NSError *error = nil;
  LFHostDiagnostics *writer = lf_test_writer(root, &error);
  LF_CHECK(writer != nil, "complete: init");
  LF_CHECK(writer.isActive, "complete: active");
  LF_CHECK(lf_test_mode(writer.bundleURL.path) == 0700,
           "complete: bundle mode");
  NSString *bundle = writer.bundleURL.path;
  LF_CHECK(lf_test_mode([bundle stringByAppendingPathComponent:@"manifest.json"])
               == 0600,
           "complete: manifest mode");
  LF_CHECK(lf_test_mode([bundle stringByAppendingPathComponent:@"INCOMPLETE"])
               == 0600,
           "complete: incomplete mode");

  LF_CHECK([writer appendEvent:lf_test_event(1U, @"advance-started")
                         error:&error],
           "complete: event 1");
  LF_CHECK([writer appendEvent:lf_test_event(2U, @"advance-completed")
                         error:&error],
           "complete: event 2");
  NSString *sidecar = [bundle stringByAppendingPathComponent:@"events.jsonl"];
  NSString *sidecarText = [NSString stringWithContentsOfFile:sidecar
                                                    encoding:NSUTF8StringEncoding
                                                       error:NULL];
  NSArray<NSString *> *sidecarLines =
      [[sidecarText componentsSeparatedByString:@"\n"]
          filteredArrayUsingPredicate:[NSPredicate predicateWithBlock:
              ^BOOL(id evaluatedObject, NSDictionary *bindings) {
                (void)bindings;
                return [(NSString *)evaluatedObject length] > 0U;
              }]];
  LF_CHECK(sidecarLines.count == 2U, "complete: sidecar line count");
  for (NSString *line in sidecarLines) {
    NSData *lineData = [line dataUsingEncoding:NSUTF8StringEncoding];
    LF_CHECK([NSJSONSerialization JSONObjectWithData:lineData
                                             options:0
                                               error:nil] != nil,
             "complete: sidecar json");
  }

  NSData *rgba = lf_test_rgba();
  LF_CHECK([writer writeFrameForBoundary:@"core"
                              checkpoint:1U
                                    rgba:rgba
                                   width:2U
                                  height:2U
                             monotonicNS:1U
                          guestAdvanceID:1U
                          hostCallbackID:@1
                                   error:&error],
           "complete: core frame");
  LF_CHECK([writer writeFrameForBoundary:@"app"
                              checkpoint:1U
                                    rgba:rgba
                                   width:2U
                                  height:2U
                             monotonicNS:1U
                          guestAdvanceID:1U
                          hostCallbackID:@2
                                   error:&error],
           "complete: app frame");
  NSString *corePath =
      [bundle stringByAppendingPathComponent:@"frames/core-frame-01.png"];
  NSString *appPath =
      [bundle stringByAppendingPathComponent:@"frames/app-frame-01.png"];
  LF_CHECK(lf_test_mode(corePath) == 0600, "complete: core png mode");
  LF_CHECK(lf_test_mode(appPath) == 0600, "complete: app png mode");
  size_t width = 0U;
  size_t height = 0U;
  LF_CHECK(lf_test_png_dimensions(corePath, &width, &height) && width == 2U &&
               height == 2U,
           "complete: core png reopen");
  LF_CHECK(lf_test_png_dimensions(appPath, &width, &height) && width == 2U &&
               height == 2U,
           "complete: app png reopen");

  LF_CHECK([writer finalizeWithReason:LFHostDiagnosticsStopUser
                               status:@"complete"
                                error:&error],
           "complete: finalize");
  LF_CHECK(!writer.isActive, "complete: inactive");
  LF_CHECK(!lf_test_exists([bundle stringByAppendingPathComponent:@"events.jsonl"]),
           "complete: no sidecar");
  LF_CHECK(!lf_test_exists([bundle stringByAppendingPathComponent:@"INCOMPLETE"]),
           "complete: no incomplete marker");
  LF_CHECK(lf_test_exists([bundle stringByAppendingPathComponent:@"summary.txt"]),
           "complete: summary");
  LF_CHECK(lf_test_exists([bundle stringByAppendingPathComponent:@"events.json"]),
           "complete: events json");
  NSDictionary *manifest =
      lf_test_json([bundle stringByAppendingPathComponent:@"manifest.json"]);
  LF_CHECK(manifest != nil, "complete: manifest parses");
  LF_CHECK([manifest[@"status"] isEqual:@"complete"],
           "complete: manifest status");
  NSDictionary *selection = manifest[@"frame_selection"];
  LF_CHECK([selection isKindOfClass:[NSDictionary class]],
           "complete: frame selection");
  LF_CHECK([selection[@"rule"] isKindOfClass:[NSString class]],
           "complete: frame selection rule");
  LF_CHECK([selection[@"elapsed_seconds"] isKindOfClass:[NSArray class]] &&
               [selection[@"elapsed_seconds"] count] == 1U,
           "complete: frame selection elapsed");
  NSString *summary =
      [NSString stringWithContentsOfFile:[bundle stringByAppendingPathComponent:
                                                   @"summary.txt"]
                               encoding:NSUTF8StringEncoding
                                  error:NULL];
  LF_CHECK([summary hasPrefix:@"LibFuturo Diagnostics\n"],
           "complete: summary header");
  LF_CHECK([summary containsString:@"\nStatus: Complete\n"],
           "complete: summary status");
  LF_CHECK([summary containsString:@"SHA-256"], "complete: summary digest");
  LF_CHECK([summary containsString:lf_test_digest()],
           "complete: summary digest value");
  LF_CHECK([summary containsString:@"Frames: 2 (core-output, app-rendered)"],
           "complete: summary frames");
  for (NSString *line in [summary componentsSeparatedByString:@"\n"]) {
    LF_CHECK(line.length <= 80U, "complete: summary wrapped at 80 columns");
  }
  NSDictionary *events =
      lf_test_json([bundle stringByAppendingPathComponent:@"events.json"]);
  LF_CHECK([events[@"events"] count] == 2U, "complete: events document");
  LF_CHECK([events[@"frames"] count] == 2U, "complete: frames document");
  return YES;
}

static BOOL lf_test_zero_frames(NSString *root) {
  NSError *error = nil;
  LFHostDiagnostics *writer = lf_test_writer(root, &error);
  LF_CHECK(writer != nil, "zero: init");
  NSString *bundle = writer.bundleURL.path;
  LF_CHECK([writer appendEvent:lf_test_event(1U, @"advance-started")
                         error:&error],
           "zero: event");
  LF_CHECK([writer finalizeWithReason:LFHostDiagnosticsStopUser
                               status:@"complete"
                                error:&error],
           "zero: finalize");
  NSDictionary *manifest =
      lf_test_json([bundle stringByAppendingPathComponent:@"manifest.json"]);
  LF_CHECK(manifest[@"frame_selection"] == nil, "zero: no frame selection");
  LF_CHECK(!lf_test_exists([bundle stringByAppendingPathComponent:@"frames"]),
           "zero: no frames directory");
  NSString *summary =
      [NSString stringWithContentsOfFile:[bundle stringByAppendingPathComponent:
                                                   @"summary.txt"]
                               encoding:NSUTF8StringEncoding
                                  error:NULL];
  LF_CHECK([summary containsString:@"No frames were captured in this session."],
           "zero: no frames summary line");
  return YES;
}

static BOOL lf_test_interrupted(NSString *root) {
  NSError *error = nil;
  LFHostDiagnostics *writer = lf_test_writer(root, &error);
  LF_CHECK(writer != nil, "interrupted: init");
  NSString *bundle = writer.bundleURL.path;
  LF_CHECK([writer appendEvent:lf_test_event(1U, @"advance-started")
                         error:&error],
           "interrupted: event 1");
  LF_CHECK([writer appendEvent:lf_test_event(2U, @"advance-completed")
                         error:&error],
           "interrupted: event 2");
  [writer abandon];
  LF_CHECK(!writer.isActive, "interrupted: inactive");
  LF_CHECK(lf_test_exists([bundle stringByAppendingPathComponent:@"INCOMPLETE"]),
           "interrupted: incomplete marker");
  NSString *sidecar = [bundle stringByAppendingPathComponent:@"events.jsonl"];
  NSString *sidecarText = [NSString stringWithContentsOfFile:sidecar
                                                    encoding:NSUTF8StringEncoding
                                                       error:NULL];
  NSArray<NSString *> *lines =
      [[sidecarText componentsSeparatedByString:@"\n"]
          filteredArrayUsingPredicate:[NSPredicate predicateWithBlock:
              ^BOOL(id evaluatedObject, NSDictionary *bindings) {
                (void)bindings;
                return [(NSString *)evaluatedObject length] > 0U;
              }]];
  LF_CHECK(lines.count == 2U, "interrupted: sidecar lines");
  NSDictionary *manifest =
      lf_test_json([bundle stringByAppendingPathComponent:@"manifest.json"]);
  LF_CHECK([manifest[@"status"] isEqual:@"recording"],
           "interrupted: manifest recording");
  LF_CHECK(!lf_test_exists([bundle stringByAppendingPathComponent:@"summary.txt"]),
           "interrupted: no summary");
  LF_CHECK(!lf_test_exists([bundle stringByAppendingPathComponent:@"events.json"]),
           "interrupted: no events json");
  return YES;
}

static BOOL lf_test_duration_bound(NSString *root) {
  NSError *error = nil;
  LFHostDiagnostics *writer = lf_test_writer(root, &error);
  LF_CHECK(writer != nil, "duration: init");
  [writer setDurationLimitNanosecondsForTesting:0U];
  LF_CHECK(![writer appendEvent:lf_test_event(1U, @"advance-started")
                          error:&error],
           "duration: append stops");
  LF_CHECK(error.code == LFHostDiagnosticsErrorStoppedAtLimit,
           "duration: stopped error");
  LF_CHECK(writer.hasReachedStopReason, "duration: reached reason");
  LF_CHECK(writer.reachedStopReason == LFHostDiagnosticsStopDuration,
           "duration: reason is duration");
  NSString *bundle = writer.bundleURL.path;
  LF_CHECK([writer finalizeWithReason:LFHostDiagnosticsStopDuration
                               status:@"stopped-at-limit"
                                error:&error],
           "duration: finalize");
  NSDictionary *manifest =
      lf_test_json([bundle stringByAppendingPathComponent:@"manifest.json"]);
  LF_CHECK([manifest[@"status"] isEqual:@"stopped-at-limit"],
           "duration: manifest status");
  LF_CHECK([manifest[@"limit"] isEqual:@"duration"],
           "duration: manifest limit");
  LF_CHECK(!lf_test_exists([bundle stringByAppendingPathComponent:@"INCOMPLETE"]),
           "duration: no incomplete marker");
  LF_CHECK(!lf_test_exists([bundle stringByAppendingPathComponent:@"events.jsonl"]),
           "duration: no sidecar");
  return YES;
}

static BOOL lf_test_write_failure(NSString *root) {
  NSError *error = nil;
  LFHostDiagnostics *writer = lf_test_writer(root, &error);
  LF_CHECK(writer != nil, "write-failure: init");
  LF_CHECK([writer appendEvent:lf_test_event(1U, @"advance-started")
                         error:&error],
           "write-failure: event");
  [writer failNextWriteForTesting];
  LF_CHECK(![writer finalizeWithReason:LFHostDiagnosticsStopUser
                                status:@"complete"
                                 error:&error],
           "write-failure: finalize fails");
  NSString *bundle = writer.bundleURL.path;
  LF_CHECK(!writer.isActive, "write-failure: inactive");
  LF_CHECK(lf_test_exists([bundle stringByAppendingPathComponent:@"INCOMPLETE"]),
           "write-failure: incomplete marker");
  NSDictionary *manifest =
      lf_test_json([bundle stringByAppendingPathComponent:@"manifest.json"]);
  LF_CHECK([manifest[@"status"] isEqual:@"recording"],
           "write-failure: manifest recording");
  return YES;
}

static BOOL lf_test_frame_write_failure(NSString *root) {
  NSError *error = nil;
  LFHostDiagnostics *writer = lf_test_writer(root, &error);
  LF_CHECK(writer != nil, "frame-write: init");
  LF_CHECK([writer appendEvent:lf_test_event(1U, @"advance-started")
                         error:&error],
           "frame-write: event");
  [writer failNextWriteForTesting];
  LF_CHECK(![writer writeFrameForBoundary:@"core"
                               checkpoint:1U
                                     rgba:lf_test_rgba()
                                    width:2U
                                   height:2U
                              monotonicNS:1U
                           guestAdvanceID:1U
                           hostCallbackID:nil
                                    error:&error],
           "frame-write: write fails");
  LF_CHECK(error.code == LFHostDiagnosticsErrorWriteFailure,
           "frame-write: write-failure error");
  LF_CHECK(!writer.isActive, "frame-write: inactive");
  NSString *bundle = writer.bundleURL.path;
  LF_CHECK(lf_test_exists([bundle stringByAppendingPathComponent:@"INCOMPLETE"]),
           "frame-write: incomplete marker");
  NSDictionary *manifest =
      lf_test_json([bundle stringByAppendingPathComponent:@"manifest.json"]);
  LF_CHECK([manifest[@"status"] isEqual:@"recording"],
           "frame-write: manifest recording");
  return YES;
}

static BOOL lf_test_root_override(NSString *root) {
  NSString *filePath =
      [root stringByAppendingPathComponent:@"not-a-directory"];
  NSData *bytes = [@"x" dataUsingEncoding:NSUTF8StringEncoding];
  LF_CHECK([bytes writeToFile:filePath atomically:NO],
           "override: create file");
  [LFHostDiagnostics
      setDiagnosticsRootURLForTesting:[NSURL fileURLWithPath:filePath]];
  NSError *error = nil;
  LFHostDiagnostics *writer = lf_test_writer(root, &error);
  [LFHostDiagnostics setDiagnosticsRootURLForTesting:nil];
  LF_CHECK(writer == nil, "override: invalid root rejected");
  LF_CHECK(error != nil, "override: error set");
  return YES;
}

static BOOL lf_test_observer_idle(void) {
  __block NSUInteger callbacks = 0U;
  __block BOOL sawAudio = NO;
  LFHostSession *session = [[LFHostSession alloc]
      initWithFrameHandler:^(LFHostFrame *frame) {
        (void)frame;
      }
             callbackQueue:dispatch_get_main_queue()
                     clock:^uint64_t {
                       return 1U;
                     }
                  observer:nil];
  LF_CHECK(session != nil, "idle: session");
  [session setDiagnosticsObserver:^(LFHostSessionEvent event,
                                    LFHostFrame *frame,
                                    NSData *audioSamples,
                                    NSUInteger capacity,
                                    uint32_t buttons) {
    (void)event;
    (void)frame;
    (void)capacity;
    (void)buttons;
    ++callbacks;
    if (audioSamples != nil) {
      sawAudio = YES;
    }
  }];
  [session setInputButtons:UINT32_C(0x0001)];
  LF_CHECK(callbacks == 1U, "idle: observer invoked");
  LF_CHECK(!sawAudio, "idle: no audio payload on input event");
  [session setDiagnosticsObserver:nil];
  [session setInputButtons:UINT32_C(0x0002)];
  LF_CHECK(callbacks == 1U, "idle: nil observer performs no work");
  return YES;
}

static BOOL lf_test_profile_identity_derivation(void) {
  lf_profile real = {.struct_size = sizeof(real)};
  LF_CHECK(lf_get_profile("nesturbator-ntsc-v1", NULL, &real) == LF_OK,
           "profile: NES profile query");
  LFHostSession *session = [[LFHostSession alloc]
      initWithFrameHandler:^(LFHostFrame *frame) {
        (void)frame;
      }
             callbackQueue:dispatch_get_main_queue()
                     clock:^uint64_t {
                       return 1U;
                     }
                  observer:nil];
  LF_CHECK(session != nil, "profile: session");
  NSString *nes =
      [session diagnosticsProfileIdentityForProfileForTesting:&real];
  LF_CHECK(nes.length > 0U, "profile: NES identity non-empty");
  LF_CHECK([nes containsString:@"nesturbator-ntsc-v1"],
           "profile: NES identity carries profile_id");
  if (real.core_id != NULL) {
    LF_CHECK([nes containsString:[NSString stringWithUTF8String:real.core_id]],
             "profile: NES identity carries core_id");
  }
  if (real.build_id != NULL) {
    LF_CHECK([nes containsString:[NSString stringWithUTF8String:real.build_id]],
             "profile: NES identity carries build_id");
  }
  /* A different profile's identity must come from its own fields, proving the
     production start path is not pinned to the NES label. build_id is NULL to
     prove nil components are omitted rather than rendered as a placeholder. */
  lf_profile other = {.struct_size = sizeof(other)};
  other.profile_id = "muhtari-ntsc-v1";
  other.core_id = "muhtari";
  other.build_id = NULL;
  NSString *otherIdentity =
      [session diagnosticsProfileIdentityForProfileForTesting:&other];
  LF_CHECK([otherIdentity isEqualToString:@"muhtari-ntsc-v1 · muhtari"],
           "profile: identity uses real fields and omits nil components");
  LF_CHECK(![otherIdentity containsString:@"nesturbator"],
           "profile: identity is not pinned to NES");
  return YES;
}

static BOOL lf_run_all(void) {
  NSString *root = lf_test_create_root();
  LF_CHECK(root != nil, "root: create");
  BOOL ok = lf_test_complete_with_frames(root) &&
            lf_test_zero_frames(root) &&
            lf_test_interrupted(root) &&
            lf_test_duration_bound(root) &&
            lf_test_write_failure(root) &&
            lf_test_frame_write_failure(root) &&
            lf_test_root_override(root) &&
            lf_test_observer_idle() &&
            lf_test_profile_identity_derivation();
  [[NSFileManager defaultManager] removeItemAtPath:root error:nil];
  return ok;
}

int main(void) {
  @autoreleasepool {
    if (!lf_run_all()) {
      (void)fprintf(stderr, "host_diagnostics: %s failed\n",
                    gFailure != NULL ? gFailure : "unknown");
      return 1;
    }
    (void)fprintf(stdout,
                  "host_diagnostics: writer=complete,interrupted,bounds "
                  "injectors=duration,write-failure,frame-write,root "
                  "observer=idle result=pass\n");
  }
  return 0;
}
