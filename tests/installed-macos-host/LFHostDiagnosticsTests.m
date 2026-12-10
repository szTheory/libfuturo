/* SPDX-License-Identifier: MIT */
#import "LFHostDiagnostics.h"
#import "LFHostDiagnosticsStore.h"
#import "LFSupportReportExport.h"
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

static NSDictionary<NSString *, id> *lf_test_failure_event(NSUInteger sequence,
                                                           NSString *type) {
  return @{
    @"event_seq" : @(sequence),
    @"event_type" : type,
    @"monotonic_ns" : @(sequence * 1000U),
  };
}

static NSDictionary<NSString *, id> *lf_test_timed_event(
    NSUInteger sequence, NSString *type, unsigned long long monotonicNS,
    NSInteger advance, NSInteger callback) {
  return @{
    @"event_seq" : @(sequence),
    @"event_type" : type,
    @"monotonic_ns" : @(monotonicNS),
    @"guest_advance_id" : advance > 0 ? (id)@(advance) : (id)[NSNull null],
    @"guest_frame_sequence" : advance > 0 ? (id)@(advance) : (id)[NSNull null],
    @"host_callback_id" : callback > 0 ? (id)@(callback) : (id)[NSNull null],
  };
}

static LFHostDiagnostics *lf_test_failure_writer(
    NSString *root, NSString *stage, NSInteger sessionCode,
    NSInteger underlyingErrorCode, NSInteger coreStatus, NSString *digest,
    NSUInteger byteLength, NSString *message, NSError **error) {
  return [[LFHostDiagnostics alloc]
      initWithFailureRootURL:[NSURL fileURLWithPath:root isDirectory:YES]
                  appVersion:@"0.1.0"
                    buildRev:@"abcdef0"
           attemptedProfile:@"auto"
                       stage:stage
            sessionErrorCode:sessionCode
        underlyingErrorCode:underlyingErrorCode
                   coreStatus:coreStatus
                 contentKind:@"user-selected"
               contentDigest:digest
          contentByteLength:byteLength
            stageDescription:@"Content read failed."
                  coreMessage:message
                       error:error];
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
  NSString *reportJSONPath =
      [bundle stringByAppendingPathComponent:@"report.json"];
  NSString *reportTextPath =
      [bundle stringByAppendingPathComponent:@"report.txt"];
  LF_CHECK(lf_test_exists(reportJSONPath), "complete: report json");
  LF_CHECK(lf_test_exists(reportTextPath), "complete: report text");
  LF_CHECK(lf_test_mode(reportJSONPath) == 0600,
           "complete: report json mode");
  LF_CHECK(lf_test_mode(reportTextPath) == 0600,
           "complete: report text mode");
  NSDictionary *report = lf_test_json(reportJSONPath);
  LF_CHECK([report[@"kind"] isEqual:@"capture"], "complete: report kind");
  LF_CHECK([report[@"report_schema"] isEqual:@1],
           "complete: report schema");
  NSDictionary *manifest =
      lf_test_json([bundle stringByAppendingPathComponent:@"manifest.json"]);
  LF_CHECK(manifest != nil, "complete: manifest parses");
  LF_CHECK([manifest[@"kind"] isEqual:@"capture"], "complete: manifest kind");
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
  LF_CHECK([writer finalizeWithReason:LFHostDiagnosticsStopUser
                               status:@"complete"
                                error:&error],
           "zero: finalize");
  NSDictionary *manifest =
      lf_test_json([bundle stringByAppendingPathComponent:@"manifest.json"]);
  LF_CHECK([manifest[@"kind"] isEqual:@"capture"], "zero: manifest kind");
  LF_CHECK([manifest[@"report_schema"] isEqual:@1],
           "zero: manifest report schema");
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

  NSString *reportPath =
      [bundle stringByAppendingPathComponent:@"report.json"];
  NSString *reportTextPath =
      [bundle stringByAppendingPathComponent:@"report.txt"];
  LF_CHECK(lf_test_mode(reportPath) == 0600, "zero: report json mode");
  LF_CHECK(lf_test_mode(reportTextPath) == 0600, "zero: report text mode");
  NSDictionary *report = lf_test_json(reportPath);
  LF_CHECK(report != nil, "zero: report parses");
  LF_CHECK([report[@"report_schema"] isEqual:@1], "zero: report schema");
  LF_CHECK([report[@"events"] count] == 0U, "zero: report events empty");
  NSDictionary *timing = report[@"timing"];
  LF_CHECK([timing[@"frame_total"] isEqual:@0], "zero: frame total zero");
  for (NSString *key in @[ @"frame_interval", @"advance_duration",
                           @"render_latency", @"input_to_sample_delay" ]) {
    NSDictionary *metric = timing[key];
    LF_CHECK([metric[@"sample_count"] isEqual:@0],
             "zero: metric sample count zero");
    LF_CHECK(metric[@"mean_ms"] == [NSNull null] &&
                 metric[@"p95_ms"] == [NSNull null] &&
                 metric[@"max_ms"] == [NSNull null],
             "zero: metric values null");
  }
  NSString *reportText =
      [NSString stringWithContentsOfFile:reportTextPath
                               encoding:NSUTF8StringEncoding
                                  error:NULL];
  LF_CHECK([reportText hasPrefix:@"LibFuturo Support Report\n"],
           "zero: report text header");
  LF_CHECK([reportText containsString:@"No events were recorded."],
           "zero: report text no events");
  LF_CHECK([reportText containsString:@"Frame interval: no samples"],
           "zero: report text no samples");
  LF_CHECK([reportText containsString:@"Timing (milliseconds;"],
           "zero: report timing header");
  LF_CHECK([reportText containsString:@"input-to-photon latency):"],
           "zero: report timing boundary");
  LF_CHECK([reportText containsString:
                        @"Input-to-sample delay is input receipt to the next"],
           "zero: report input note");
  LF_CHECK([reportText containsString:
                        @"To share, choose Game > Copy Support Report."],
           "zero: report share line");
  for (NSString *line in [reportText componentsSeparatedByString:@"\n"]) {
    LF_CHECK(line.length <= 80U, "zero: report wrapped at 80 columns");
  }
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
  LF_CHECK([manifest[@"kind"] isEqual:@"capture"],
           "interrupted: manifest kind");
  LF_CHECK(!lf_test_exists([bundle stringByAppendingPathComponent:@"summary.txt"]),
           "interrupted: no summary");
  LF_CHECK(!lf_test_exists([bundle stringByAppendingPathComponent:@"events.json"]),
           "interrupted: no events json");
  LF_CHECK(!lf_test_exists([bundle stringByAppendingPathComponent:@"report.json"]),
           "interrupted: no report json");
  LF_CHECK(!lf_test_exists([bundle stringByAppendingPathComponent:@"report.txt"]),
           "interrupted: no report text");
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
  LF_CHECK([manifest[@"kind"] isEqual:@"capture"],
           "duration: manifest kind");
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
  LF_CHECK(!lf_test_exists([bundle stringByAppendingPathComponent:@"report.json"]),
           "write-failure: no report json");
  LF_CHECK(!lf_test_exists([bundle stringByAppendingPathComponent:@"report.txt"]),
           "write-failure: no report text");
  NSDictionary *manifest =
      lf_test_json([bundle stringByAppendingPathComponent:@"manifest.json"]);
  LF_CHECK([manifest[@"status"] isEqual:@"recording"],
           "write-failure: manifest recording");
  LF_CHECK([manifest[@"kind"] isEqual:@"capture"],
           "write-failure: manifest kind");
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

static BOOL lf_test_failure_basic(NSString *root) {
  NSError *error = nil;
  LFHostDiagnostics *writer =
      lf_test_failure_writer(root, LFHostDiagnosticsFailureStageContentRead, 3,
                             1, 0, nil, 0U, nil, &error);
  LF_CHECK(writer != nil, "failure-basic: init");
  LF_CHECK(!writer.isActive, "failure-basic: inactive before finalize");
  NSString *bundle = writer.bundleURL.path;
  LF_CHECK(!lf_test_exists([bundle stringByAppendingPathComponent:@"events.jsonl"]),
           "failure-basic: no sidecar");
  LF_CHECK(!lf_test_exists([bundle stringByAppendingPathComponent:@"INCOMPLETE"]),
           "failure-basic: no incomplete marker");
  NSArray<NSDictionary<NSString *, id> *> *events = @[
    lf_test_failure_event(1U, @"open-requested"),
    lf_test_failure_event(2U, @"open-failed"),
  ];
  LF_CHECK([writer finalizeFailureWithEvents:events error:&error],
           "failure-basic: finalize");
  LF_CHECK(!writer.isActive, "failure-basic: inactive after finalize");
  NSDictionary *failure =
      lf_test_json([bundle stringByAppendingPathComponent:@"failure.json"]);
  LF_CHECK(failure != nil, "failure-basic: failure.json parses");
  LF_CHECK([failure[@"kind"] isEqual:@"failure"], "failure-basic: kind");
  LF_CHECK([failure[@"stage"] isEqual:@"content-read"],
           "failure-basic: stage");
  LF_CHECK([failure[@"error"][@"code"] isEqual:@3], "failure-basic: code");
  LF_CHECK([failure[@"error"][@"underlying_code"] isEqual:@1],
           "failure-basic: underlying code");
  LF_CHECK(failure[@"content"] == nil, "failure-basic: no content");
  LF_CHECK(failure[@"core_message"] == nil, "failure-basic: no message");
  LF_CHECK([failure[@"events"] count] == 2U, "failure-basic: events");
  NSDictionary *manifest =
      lf_test_json([bundle stringByAppendingPathComponent:@"manifest.json"]);
  LF_CHECK(manifest != nil, "failure-basic: manifest parses");
  LF_CHECK([manifest[@"kind"] isEqual:@"failure"], "failure-basic: manifest kind");
  LF_CHECK([manifest[@"status"] isEqual:@"complete"],
           "failure-basic: manifest status");
  LF_CHECK([manifest[@"events"] isEqual:@2], "failure-basic: manifest events");
  LF_CHECK([manifest[@"frames"] isEqual:@0], "failure-basic: manifest frames");
  LF_CHECK(manifest[@"content"] == nil, "failure-basic: manifest no content");
  NSString *summary =
      [NSString stringWithContentsOfFile:[bundle stringByAppendingPathComponent:
                                                   @"summary.txt"]
                               encoding:NSUTF8StringEncoding
                                  error:NULL];
  LF_CHECK([summary hasPrefix:@"LibFuturo Diagnostics — Failure\n"],
           "failure-basic: summary header");
  LF_CHECK([summary containsString:@"\nStage: content-read\n"],
           "failure-basic: summary stage");
  LF_CHECK([summary containsString:@"\nError: session code 3 (underlying 1)\n"],
           "failure-basic: summary error");
  LF_CHECK([summary containsString:
                        @"\nEvents: 2 (last 2 before the failure)\n"],
           "failure-basic: summary events");
  LF_CHECK([summary containsString:
                        @"This is in-app failure evidence; it is not a crash "
                        @"report."],
           "failure-basic: summary crash notice");
  LF_CHECK(!lf_test_exists([bundle stringByAppendingPathComponent:@"events.json"]),
           "failure-basic: no events json");
  LF_CHECK(!lf_test_exists([bundle stringByAppendingPathComponent:@"frames"]),
           "failure-basic: no frames");
  LF_CHECK(lf_test_exists([bundle stringByAppendingPathComponent:@"report.json"]),
           "failure-basic: report json");
  LF_CHECK(lf_test_exists([bundle stringByAppendingPathComponent:@"report.txt"]),
           "failure-basic: report text");
  LF_CHECK(lf_test_mode([bundle stringByAppendingPathComponent:@"report.json"])
               == 0600,
           "failure-basic: report json mode");
  LF_CHECK(lf_test_mode([bundle stringByAppendingPathComponent:@"report.txt"])
               == 0600,
           "failure-basic: report text mode");
  NSDictionary *report =
      lf_test_json([bundle stringByAppendingPathComponent:@"report.json"]);
  LF_CHECK([report[@"kind"] isEqual:@"failure"], "failure-basic: report kind");
  LF_CHECK([report[@"failure"][@"stage"] isEqual:@"content-read"],
           "failure-basic: report stage");
  LF_CHECK([manifest[@"report_schema"] isEqual:@1],
           "failure-basic: manifest report schema");
  return YES;
}

static BOOL lf_test_failure_ring(NSString *root) {
  NSError *error = nil;
  LFHostDiagnostics *writer =
      lf_test_failure_writer(root, LFHostDiagnosticsFailureStageContentRead, 3,
                             1, 0, nil, 0U, nil, &error);
  LF_CHECK(writer != nil, "failure-ring: init");
  NSMutableArray<NSDictionary<NSString *, id> *> *events =
      [NSMutableArray array];
  for (NSUInteger index = 1U; index <= 40U; ++index) {
    [events addObject:lf_test_failure_event(index, @"load-started")];
  }
  LF_CHECK([writer finalizeFailureWithEvents:events error:&error],
           "failure-ring: finalize");
  NSString *bundle = writer.bundleURL.path;
  NSDictionary *failure =
      lf_test_json([bundle stringByAppendingPathComponent:@"failure.json"]);
  NSArray *written = failure[@"events"];
  LF_CHECK([written count] == 32U, "failure-ring: keeps last 32");
  LF_CHECK([written.firstObject[@"event_seq"] isEqual:@9],
           "failure-ring: drops oldest");
  LF_CHECK([written.lastObject[@"event_seq"] isEqual:@40],
           "failure-ring: keeps newest");
  NSDictionary *manifest =
      lf_test_json([bundle stringByAppendingPathComponent:@"manifest.json"]);
  LF_CHECK([manifest[@"events"] isEqual:@32],
           "failure-ring: manifest count");
  return YES;
}

static BOOL lf_test_failure_message_redaction(NSString *root) {
  NSArray<NSString *> *pathMessages = @[
    @"/tmp/game.nes",
    @"game.nes",
    @"unsupported mapper\nStatus: Complete",
    @"unsupported mapper\rStatus: Complete",
    [NSString stringWithFormat:@"unsupported mapper%CStatus: Complete",
                               (unichar)0x0001],
    [NSString stringWithFormat:@"unsupported mapper%CStatus: Complete",
                               (unichar)0x0085],
    [NSString stringWithFormat:@"unsupported mapper%CStatus: Complete",
                               (unichar)0x2028],
    [NSString stringWithFormat:@"unsupported mapper%CStatus: Complete",
                               (unichar)0x2029],
  ];
  for (NSString *message in pathMessages) {
    NSError *error = nil;
    LFHostDiagnostics *writer = lf_test_failure_writer(
        root, LFHostDiagnosticsFailureStageContentRead, 3, 1, 0, nil, 0U,
        message, &error);
    LF_CHECK(writer != nil, "failure-message: init");
    NSArray *events = @[ lf_test_failure_event(1U, @"open-failed") ];
    LF_CHECK([writer finalizeFailureWithEvents:events error:&error],
             "failure-message: finalize");
    NSString *bundle = writer.bundleURL.path;
    NSDictionary *failure =
        lf_test_json([bundle stringByAppendingPathComponent:@"failure.json"]);
    LF_CHECK(failure[@"core_message"] == nil,
             "failure-message: path/control-bearing message omitted");
    LF_CHECK([failure[@"error"][@"code"] isEqual:@3],
             "failure-message: codes retained");
    NSDictionary *report =
        lf_test_json([bundle stringByAppendingPathComponent:@"report.json"]);
    LF_CHECK(report[@"failure"][@"core_message"] == nil,
             "failure-message: report omits the message");
    NSString *summary =
        [NSString stringWithContentsOfFile:
                      [bundle stringByAppendingPathComponent:@"summary.txt"]
                                  encoding:NSUTF8StringEncoding
                                     error:NULL];
    LF_CHECK(summary != nil && ![summary containsString:@"Message:"],
             "failure-message: summary has no injected message line");
  }
  NSError *error = nil;
  LFHostDiagnostics *writer = lf_test_failure_writer(
      root, LFHostDiagnosticsFailureStageContentRead, 3, 1, 0, nil, 0U,
      @"unsupported mapper 1", &error);
  LF_CHECK(writer != nil, "failure-message: plain init");
  NSArray *events = @[ lf_test_failure_event(1U, @"open-failed") ];
  LF_CHECK([writer finalizeFailureWithEvents:events error:&error],
           "failure-message: plain finalize");
  NSDictionary *failure =
      lf_test_json([writer.bundleURL.path
          stringByAppendingPathComponent:@"failure.json"]);
  LF_CHECK([failure[@"core_message"] isEqual:@"unsupported mapper 1"],
           "failure-message: plain message retained");
  return YES;
}

static BOOL lf_test_failure_rejects(NSString *root) {
  NSError *error = nil;
  LFHostDiagnostics *unknownStage =
      lf_test_failure_writer(root, @"unknown-stage", 3, 1, 0, nil, 0U, nil,
                             &error);
  LF_CHECK(unknownStage == nil, "failure-reject: unknown stage");
  LF_CHECK(error.code == LFHostDiagnosticsErrorInvalidRequest,
           "failure-reject: unknown stage code");
  error = nil;
  LFHostDiagnostics *zeroCode = lf_test_failure_writer(
      root, LFHostDiagnosticsFailureStageContentRead, 0, 1, 0, nil, 0U, nil,
      &error);
  LF_CHECK(zeroCode == nil, "failure-reject: zero session code");
  LF_CHECK(error.code == LFHostDiagnosticsErrorInvalidRequest,
           "failure-reject: zero code error");
  NSString *longMessage =
      [@"" stringByPaddingToLength:513U withString:@"a" startingAtIndex:0U];
  error = nil;
  LFHostDiagnostics *longMessageWriter = lf_test_failure_writer(
      root, LFHostDiagnosticsFailureStageContentRead, 3, 1, 0, nil, 0U,
      longMessage, &error);
  LF_CHECK(longMessageWriter == nil, "failure-reject: over-limit message");
  LF_CHECK(error.code == LFHostDiagnosticsErrorInvalidRequest,
           "failure-reject: over-limit message error");
  return YES;
}

static BOOL lf_test_report_timing(NSString *root) {
  NSError *error = nil;
  LFHostDiagnostics *writer = lf_test_writer(root, &error);
  LF_CHECK(writer != nil, "report-timing: init");
  NSArray<NSDictionary<NSString *, id> *> *events = @[
    lf_test_timed_event(1U, @"input-received", 1000000ULL, 1, 0),
    lf_test_timed_event(2U, @"input-sampled", 3500000ULL, 1, 0),
    lf_test_timed_event(3U, @"advance-started", 4000000ULL, 1, 0),
    lf_test_timed_event(4U, @"advance-completed", 20000000ULL, 1, 0),
    lf_test_timed_event(5U, @"frame-output", 30000000ULL, 1, 0),
    lf_test_timed_event(6U, @"frame-output", 46666667ULL, 2, 0),
    lf_test_timed_event(7U, @"render-started", 50000000ULL, 2, 7),
    lf_test_timed_event(8U, @"render-completed", 53000000ULL, 2, 7),
    lf_test_timed_event(9U, @"audio-output", 60000000ULL, 3, 0),
    lf_test_timed_event(10U, @"audio-submitted", 61000000ULL, 4, 5),
    lf_test_timed_event(11U, @"audio-output", 62000000ULL, 4, 0),
    lf_test_timed_event(12U, @"input-received", 70000000ULL, 5, 0),
    lf_test_timed_event(13U, @"advance-completed", 80000000ULL, 9, 0),
  ];
  for (NSDictionary<NSString *, id> *event in events) {
    LF_CHECK([writer appendEvent:event error:&error],
             "report-timing: append");
  }
  LF_CHECK([writer finalizeWithReason:LFHostDiagnosticsStopUser
                               status:@"complete"
                                error:&error],
           "report-timing: finalize");
  NSDictionary *report =
      lf_test_json([writer.bundleURL.path
          stringByAppendingPathComponent:@"report.json"]);
  LF_CHECK(report != nil, "report-timing: report parses");
  LF_CHECK([report[@"events"] count] == 13U, "report-timing: all events");
  NSDictionary *timing = report[@"timing"];
  LF_CHECK([timing[@"frame_total"] isEqual:@2],
           "report-timing: frame total");
  struct {
    NSString *key;
    NSString *value;
  } metrics[] = {
    {@"frame_interval", @"16.667"},
    {@"advance_duration", @"16.000"},
    {@"render_latency", @"3.000"},
    {@"input_to_sample_delay", @"2.500"},
  };
  for (NSUInteger index = 0U;
       index < sizeof(metrics) / sizeof(metrics[0]); ++index) {
    NSDictionary *metric = timing[metrics[index].key];
    LF_CHECK([metric[@"sample_count"] isEqual:@1],
             "report-timing: one sample");
    LF_CHECK([metric[@"mean_ms"] isEqual:metrics[index].value],
             "report-timing: mean value");
    LF_CHECK([metric[@"mean_ms"] isEqual:metric[@"p95_ms"]] &&
                 [metric[@"mean_ms"] isEqual:metric[@"max_ms"]],
             "report-timing: one-sample equality");
  }
  LF_CHECK([timing[@"dropped_audio_intervals"] isEqual:@1],
           "report-timing: dropped audio");
  NSString *reportText =
      [NSString stringWithContentsOfFile:[writer.bundleURL.path
                                            stringByAppendingPathComponent:
                                                @"report.txt"]
                               encoding:NSUTF8StringEncoding
                                  error:NULL];
  LF_CHECK([reportText containsString:
                        @"Frame interval: mean 16.667 ms · p95 16.667 ms · "
                        @"max 16.667 ms (1 samples)"],
           "report-timing: metric line");
  return YES;
}

static BOOL lf_test_report_tail(NSString *root) {
  NSError *error = nil;
  LFHostDiagnostics *writer = lf_test_writer(root, &error);
  LF_CHECK(writer != nil, "report-tail: init");
  for (NSUInteger index = 1U; index <= 25U; ++index) {
    LF_CHECK([writer appendEvent:lf_test_event(index, @"input-received")
                           error:&error],
             "report-tail: append");
  }
  LF_CHECK([writer finalizeWithReason:LFHostDiagnosticsStopUser
                               status:@"complete"
                                error:&error],
           "report-tail: finalize");
  NSDictionary *report =
      lf_test_json([writer.bundleURL.path
          stringByAppendingPathComponent:@"report.json"]);
  NSArray *events = report[@"events"];
  LF_CHECK([events count] == 20U, "report-tail: keeps last 20");
  LF_CHECK([events.firstObject[@"event_seq"] isEqual:@6],
           "report-tail: drops oldest");
  LF_CHECK([events.lastObject[@"event_seq"] isEqual:@25],
           "report-tail: keeps newest");
  NSDictionary *bounds = report[@"bounds"];
  LF_CHECK([bounds[@"events_recorded"] isEqual:@25],
           "report-tail: recorded count");
  LF_CHECK([bounds[@"events_included"] isEqual:@20],
           "report-tail: included count");
  return YES;
}

static BOOL lf_test_failure_empty_report(NSString *root) {
  NSError *error = nil;
  LFHostDiagnostics *writer =
      lf_test_failure_writer(root, LFHostDiagnosticsFailureStageContentRead, 3,
                             1, 0, nil, 0U, nil, &error);
  LF_CHECK(writer != nil, "failure-empty: init");
  LF_CHECK([writer finalizeFailureWithEvents:@[] error:&error],
           "failure-empty: finalize");
  NSString *bundle = writer.bundleURL.path;
  NSDictionary *report =
      lf_test_json([bundle stringByAppendingPathComponent:@"report.json"]);
  LF_CHECK(report != nil, "failure-empty: report parses");
  LF_CHECK([report[@"kind"] isEqual:@"failure"], "failure-empty: kind");
  NSDictionary *failure = report[@"failure"];
  LF_CHECK([failure[@"stage"] isEqual:@"content-read"],
           "failure-empty: stage");
  LF_CHECK([failure[@"error"][@"code"] isEqual:@3],
           "failure-empty: error code");
  NSDictionary *timing = report[@"timing"];
  for (NSString *key in @[ @"frame_interval", @"advance_duration",
                           @"render_latency", @"input_to_sample_delay" ]) {
    NSDictionary *metric = timing[key];
    LF_CHECK([metric[@"sample_count"] isEqual:@0],
             "failure-empty: metric sample count");
    LF_CHECK(metric[@"mean_ms"] == [NSNull null] &&
                 metric[@"p95_ms"] == [NSNull null] &&
                 metric[@"max_ms"] == [NSNull null],
             "failure-empty: metric null");
  }
  NSString *reportText =
      [NSString stringWithContentsOfFile:[bundle
                                            stringByAppendingPathComponent:
                                                @"report.txt"]
                               encoding:NSUTF8StringEncoding
                                  error:NULL];
  LF_CHECK([reportText containsString:@"No events were recorded."],
           "failure-empty: no events line");
  return YES;
}

static BOOL lf_test_report_write_failure_capture(NSString *root) {
  NSError *error = nil;
  LFHostDiagnostics *writer = lf_test_writer(root, &error);
  LF_CHECK(writer != nil, "report-write-capture: init");
  LF_CHECK([writer appendEvent:lf_test_event(1U, @"advance-started")
                         error:&error],
           "report-write-capture: event");
  [writer setReportWriteFailureForTesting:YES];
  LF_CHECK(![writer finalizeWithReason:LFHostDiagnosticsStopUser
                                status:@"complete"
                                 error:&error],
           "report-write-capture: finalize fails");
  NSString *bundle = writer.bundleURL.path;
  LF_CHECK(!writer.isActive, "report-write-capture: inactive");
  LF_CHECK(lf_test_mode(bundle) == 0700,
           "report-write-capture: bundle stays private");
  LF_CHECK(lf_test_exists([bundle stringByAppendingPathComponent:@"INCOMPLETE"]),
           "report-write-capture: incomplete marker");
  LF_CHECK(lf_test_exists([bundle stringByAppendingPathComponent:@"events.jsonl"]),
           "report-write-capture: sidecar readable");
  LF_CHECK(!lf_test_exists([bundle stringByAppendingPathComponent:@"events.json"]),
           "report-write-capture: no events json");
  LF_CHECK(!lf_test_exists([bundle stringByAppendingPathComponent:@"summary.txt"]),
           "report-write-capture: no summary");
  LF_CHECK(!lf_test_exists([bundle stringByAppendingPathComponent:@"report.json"]),
           "report-write-capture: no report json");
  LF_CHECK(!lf_test_exists([bundle stringByAppendingPathComponent:@"report.txt"]),
           "report-write-capture: no report text");
  NSDictionary *manifest =
      lf_test_json([bundle stringByAppendingPathComponent:@"manifest.json"]);
  LF_CHECK([manifest[@"status"] isEqual:@"recording"],
           "report-write-capture: manifest recording");
  LF_CHECK([manifest[@"kind"] isEqual:@"capture"],
           "report-write-capture: manifest kind");
  return YES;
}

static BOOL lf_test_report_write_failure_capture_midpair(NSString *root) {
  NSError *error = nil;
  LFHostDiagnostics *writer = lf_test_writer(root, &error);
  LF_CHECK(writer != nil, "report-write-capture-mid: init");
  LF_CHECK([writer appendEvent:lf_test_event(1U, @"advance-started")
                         error:&error],
           "report-write-capture-mid: event");
  [writer
      setReportWriteFailureStageForTesting:
          LFHostDiagnosticsReportWriteFailureBetweenReportWrites];
  LF_CHECK(![writer finalizeWithReason:LFHostDiagnosticsStopUser
                                status:@"complete"
                                 error:&error],
           "report-write-capture-mid: finalize fails");
  NSString *bundle = writer.bundleURL.path;
  LF_CHECK(!writer.isActive, "report-write-capture-mid: inactive");
  LF_CHECK(lf_test_mode(bundle) == 0700,
           "report-write-capture-mid: bundle stays private");
  LF_CHECK(lf_test_exists([bundle stringByAppendingPathComponent:@"INCOMPLETE"]),
           "report-write-capture-mid: incomplete marker");
  LF_CHECK(lf_test_exists([bundle stringByAppendingPathComponent:@"events.jsonl"]),
           "report-write-capture-mid: sidecar readable");
  LF_CHECK(!lf_test_exists([bundle stringByAppendingPathComponent:@"report.json"]),
           "report-write-capture-mid: no report json");
  LF_CHECK(!lf_test_exists([bundle stringByAppendingPathComponent:@"report.txt"]),
           "report-write-capture-mid: no report text");
  return YES;
}

static BOOL lf_test_report_write_failure_failure(NSString *root) {
  NSError *error = nil;
  LFHostDiagnostics *writer =
      lf_test_failure_writer(root, LFHostDiagnosticsFailureStageContentRead, 3,
                             1, 0, nil, 0U, nil, &error);
  LF_CHECK(writer != nil, "report-write-failure: init");
  NSArray<NSDictionary<NSString *, id> *> *events =
      @[ lf_test_failure_event(1U, @"open-failed") ];
  [writer setReportWriteFailureForTesting:YES];
  LF_CHECK(![writer finalizeFailureWithEvents:events error:&error],
           "report-write-failure: finalize fails");
  NSString *bundle = writer.bundleURL.path;
  const NSInteger bundleMode = lf_test_mode(bundle);
  LF_CHECK(bundleMode == 0700 || bundleMode == -1,
           "report-write-failure: directory absent or private");
  for (NSString *name in @[
         @"failure.json", @"summary.txt", @"manifest.json", @"report.json",
         @"report.txt"
       ]) {
    LF_CHECK(!lf_test_exists([bundle stringByAppendingPathComponent:name]),
             "report-write-failure: no partial evidence file");
  }
  return YES;
}

static BOOL lf_test_report_write_failure_failure_midpair(NSString *root) {
  NSError *error = nil;
  LFHostDiagnostics *writer =
      lf_test_failure_writer(root, LFHostDiagnosticsFailureStageContentRead, 3,
                             1, 0, nil, 0U, nil, &error);
  LF_CHECK(writer != nil, "report-write-failure-mid: init");
  NSArray<NSDictionary<NSString *, id> *> *events =
      @[ lf_test_failure_event(1U, @"open-failed") ];
  [writer
      setReportWriteFailureStageForTesting:
          LFHostDiagnosticsReportWriteFailureBetweenReportWrites];
  LF_CHECK(![writer finalizeFailureWithEvents:events error:&error],
           "report-write-failure-mid: finalize fails");
  NSString *bundle = writer.bundleURL.path;
  const NSInteger bundleMode = lf_test_mode(bundle);
  LF_CHECK(bundleMode == 0700 || bundleMode == -1,
           "report-write-failure-mid: directory absent or private");
  for (NSString *name in @[
         @"failure.json", @"summary.txt", @"manifest.json", @"report.json",
         @"report.txt"
       ]) {
    LF_CHECK(!lf_test_exists([bundle stringByAppendingPathComponent:name]),
             "report-write-failure-mid: no partial evidence file");
  }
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

static NSArray<NSString *> *lf_test_dir_entries(NSString *path) {
  NSArray<NSString *> *entries =
      [[NSFileManager defaultManager] contentsOfDirectoryAtPath:path
                                                          error:NULL];
  return entries != nil ? entries : @[];
}

static BOOL lf_test_write_private_file(NSString *path, NSData *data) {
  if (![data writeToFile:path atomically:NO]) {
    return NO;
  }
  return chmod(path.fileSystemRepresentation, 0600) == 0;
}

static NSString *lf_test_export_bundle(NSString *root, NSString *name,
                                       NSData *text, NSData *json) {
  NSString *bundle = [root stringByAppendingPathComponent:name];
  if (mkdir(bundle.fileSystemRepresentation, 0700) != 0) {
    return nil;
  }
  if (chmod(bundle.fileSystemRepresentation, 0700) != 0) {
    return nil;
  }
  if (!lf_test_write_private_file(
          [bundle stringByAppendingPathComponent:@"report.txt"], text) ||
      !lf_test_write_private_file(
          [bundle stringByAppendingPathComponent:@"report.json"], json)) {
    return nil;
  }
  return bundle;
}

static NSData *lf_test_data(NSString *string) {
  return [string dataUsingEncoding:NSUTF8StringEncoding];
}

/* ---- LFHostDiagnosticsStore retention matrix --------------------------- */

static NSString *lf_test_store_root(NSString *parent, NSString *name) {
  NSString *root = [parent stringByAppendingPathComponent:name];
  if (mkdir(root.fileSystemRepresentation, 0700) != 0) {
    return nil;
  }
  if (chmod(root.fileSystemRepresentation, 0700) != 0) {
    return nil;
  }
  return root;
}

static NSString *lf_test_store_bundle(NSString *root, NSString *name,
                                      NSString *manifestJSON,
                                      BOOL incomplete) {
  NSString *bundle = [root stringByAppendingPathComponent:name];
  if (mkdir(bundle.fileSystemRepresentation, 0700) != 0) {
    return nil;
  }
  if (chmod(bundle.fileSystemRepresentation, 0700) != 0) {
    return nil;
  }
  if (!lf_test_write_private_file(
          [bundle stringByAppendingPathComponent:@"manifest.json"],
          lf_test_data(manifestJSON))) {
    return nil;
  }
  if (incomplete &&
      !lf_test_write_private_file(
          [bundle stringByAppendingPathComponent:@"INCOMPLETE"],
          lf_test_data(@"x"))) {
    return nil;
  }
  return bundle;
}

static BOOL lf_test_store_finalized_before_incomplete(NSString *parent) {
  NSString *root = lf_test_store_root(parent, @"store-order");
  LF_CHECK(root != nil, "store-order: root");
  NSString *oldest =
      lf_test_store_bundle(root, @"2026-01-01T00-00-01",
                           @"{\"status\":\"complete\"}", NO);
  NSString *second =
      lf_test_store_bundle(root, @"2026-01-01T00-00-02",
                           @"{\"status\":\"stopped-at-limit\"}", NO);
  NSString *interrupted =
      lf_test_store_bundle(root, @"2026-01-01T00-00-03",
                           @"{\"status\":\"recording\"}", YES);
  LF_CHECK(oldest != nil && second != nil && interrupted != nil,
           "store-order: bundles");
  const NSUInteger removed = [LFHostDiagnosticsStore
      pruneRootURL:[NSURL fileURLWithPath:root isDirectory:YES]
      leavingAtMost:1U
        protecting:nil];
  LF_CHECK(removed == 2U, "store-order: removed both finalized bundles");
  LF_CHECK(!lf_test_exists(oldest), "store-order: oldest finalized removed");
  LF_CHECK(!lf_test_exists(second), "store-order: newer finalized removed");
  LF_CHECK(lf_test_exists(interrupted),
           "store-order: incomplete kept after finalized exhaustion");
  return YES;
}

static BOOL lf_test_store_incomplete_after_finalized(NSString *parent) {
  NSString *root = lf_test_store_root(parent, @"store-incomplete");
  LF_CHECK(root != nil, "store-incomplete: root");
  NSString *onlyFinalized =
      lf_test_store_bundle(root, @"2026-01-01T00-00-01",
                           @"{\"status\":\"complete\"}", NO);
  NSString *oldestIncomplete =
      lf_test_store_bundle(root, @"2026-01-01T00-00-02",
                           @"{\"status\":\"recording\"}", YES);
  NSString *newestIncomplete =
      lf_test_store_bundle(root, @"2026-01-01T00-00-03",
                           @"{\"status\":\"recording\"}", YES);
  LF_CHECK(onlyFinalized != nil && oldestIncomplete != nil &&
               newestIncomplete != nil,
           "store-incomplete: bundles");
  const NSUInteger removed = [LFHostDiagnosticsStore
      pruneRootURL:[NSURL fileURLWithPath:root isDirectory:YES]
      leavingAtMost:1U
        protecting:nil];
  LF_CHECK(removed == 2U, "store-incomplete: removed finalized then oldest");
  LF_CHECK(!lf_test_exists(onlyFinalized),
           "store-incomplete: finalized removed first");
  LF_CHECK(!lf_test_exists(oldestIncomplete),
           "store-incomplete: oldest incomplete removed after finalized");
  LF_CHECK(lf_test_exists(newestIncomplete),
           "store-incomplete: newest incomplete survives");
  return YES;
}

static BOOL lf_test_store_protection(NSString *parent) {
  NSString *finalizedRoot = lf_test_store_root(parent, @"store-protect-final");
  LF_CHECK(finalizedRoot != nil, "store-protect-final: root");
  NSString *protectedFinalized =
      lf_test_store_bundle(finalizedRoot, @"2026-01-01T00-00-01",
                           @"{\"status\":\"complete\"}", NO);
  NSString *victimFinalized =
      lf_test_store_bundle(finalizedRoot, @"2026-01-01T00-00-02",
                           @"{\"status\":\"complete\"}", NO);
  LF_CHECK(protectedFinalized != nil && victimFinalized != nil,
           "store-protect-final: bundles");
  NSUInteger removed = [LFHostDiagnosticsStore
      pruneRootURL:[NSURL fileURLWithPath:finalizedRoot isDirectory:YES]
      leavingAtMost:1U
        protecting:@[
          [NSURL fileURLWithPath:protectedFinalized isDirectory:YES]
        ]];
  LF_CHECK(removed == 1U, "store-protect-final: removed the unprotected bundle");
  LF_CHECK(lf_test_exists(protectedFinalized),
           "store-protect-final: protected finalized survives");
  LF_CHECK(!lf_test_exists(victimFinalized),
           "store-protect-final: unprotected finalized removed");

  NSString *incompleteRoot = lf_test_store_root(parent, @"store-protect-incomplete");
  LF_CHECK(incompleteRoot != nil, "store-protect-incomplete: root");
  NSString *finalized =
      lf_test_store_bundle(incompleteRoot, @"2026-01-01T00-00-01",
                           @"{\"status\":\"complete\"}", NO);
  NSString *protectedIncomplete =
      lf_test_store_bundle(incompleteRoot, @"2026-01-01T00-00-02",
                           @"{\"status\":\"recording\"}", YES);
  NSString *victimIncomplete =
      lf_test_store_bundle(incompleteRoot, @"2026-01-01T00-00-03",
                           @"{\"status\":\"recording\"}", YES);
  LF_CHECK(finalized != nil && protectedIncomplete != nil &&
               victimIncomplete != nil,
           "store-protect-incomplete: bundles");
  removed = [LFHostDiagnosticsStore
      pruneRootURL:[NSURL fileURLWithPath:incompleteRoot isDirectory:YES]
      leavingAtMost:1U
        protecting:@[
          [NSURL fileURLWithPath:protectedIncomplete isDirectory:YES]
        ]];
  LF_CHECK(removed == 2U,
           "store-protect-incomplete: removed finalized and unprotected");
  LF_CHECK(lf_test_exists(protectedIncomplete),
           "store-protect-incomplete: protected incomplete survives");
  LF_CHECK(!lf_test_exists(victimIncomplete),
           "store-protect-incomplete: unprotected incomplete removed");
  return YES;
}

static BOOL lf_test_store_deletion_failure(NSString *parent) {
  NSString *root = lf_test_store_root(parent, @"store-failure");
  LF_CHECK(root != nil, "store-failure: root");
  NSString *first =
      lf_test_store_bundle(root, @"2026-01-01T00-00-01",
                           @"{\"status\":\"complete\"}", NO);
  NSString *second =
      lf_test_store_bundle(root, @"2026-01-01T00-00-02",
                           @"{\"status\":\"complete\"}", NO);
  LF_CHECK(first != nil && second != nil, "store-failure: bundles");
  [LFHostDiagnosticsStore
      setPruneDeletionFailureBundleNameForTesting:@"2026-01-01T00-00-01"];
  const NSUInteger removed = [LFHostDiagnosticsStore
      pruneRootURL:[NSURL fileURLWithPath:root isDirectory:YES]
      leavingAtMost:1U
        protecting:nil];
  LF_CHECK(removed == 1U,
           "store-failure: the forced bundle was not counted as removed");
  LF_CHECK(lf_test_exists(first),
           "store-failure: original name restored after failed deletion");
  LF_CHECK(!lf_test_exists(second),
           "store-failure: the next eligible bundle was removed");
  NSArray<NSString *> *entries = lf_test_dir_entries(root);
  LF_CHECK(entries.count == 1U,
           "store-failure: no hidden quarantine left behind");
  LF_CHECK([entries.firstObject
               isEqualToString:@"2026-01-01T00-00-01"],
           "store-failure: only the restored bundle remains");
  return YES;
}

static BOOL lf_test_store_partial_delete_quarantine(NSString *parent) {
  /* A deletion that removed some files before failing must leave the remnant
     under its hidden quarantine name, never under the real bundle name. */
  NSString *root = lf_test_store_root(parent, @"store-partial-quarantine");
  LF_CHECK(root != nil, "store-partial-quarantine: root");
  NSString *bundle =
      lf_test_store_bundle(root, @"partial-bundle",
                           @"{\"status\":\"complete\"}", NO);
  LF_CHECK(bundle != nil, "store-partial-quarantine: bundle");
  [LFHostDiagnosticsStore
      setPartialDeletionFailureBundleNamesForTesting:
          [NSSet setWithObject:@"partial-bundle"]];
  NSDictionary<NSString *, id> *result = [LFHostDiagnosticsStore
      deleteAllBundlesUnderRootURL:[NSURL fileURLWithPath:root
                                               isDirectory:YES]];
  [LFHostDiagnosticsStore setPartialDeletionFailureBundleNamesForTesting:nil];
  LF_CHECK([result[@"removed"] unsignedIntegerValue] == 0U,
           "store-partial-quarantine: not counted as removed");
  LF_CHECK([result[@"failed"] unsignedIntegerValue] == 1U,
           "store-partial-quarantine: counted as failed");
  LF_CHECK(!lf_test_exists(bundle),
           "store-partial-quarantine: no half-deleted tree under real name");
  NSArray<NSString *> *entries = lf_test_dir_entries(root);
  LF_CHECK(entries.count == 1U,
           "store-partial-quarantine: only the hidden remnant remains");
  LF_CHECK([entries.firstObject hasPrefix:@".partial-bundle.prune."],
           "store-partial-quarantine: remnant stays quarantined");
  LF_CHECK(lf_test_exists(root),
           "store-partial-quarantine: root kept by the hidden entry");
  /* A later delete-all must see and sweep the hidden remnant, so the announced
     "choose Delete All Local Diagnostics again to retry" actually finishes the
     removal instead of reporting an empty root. */
  LF_CHECK([LFHostDiagnosticsStore
               hasDeletableDiagnosticsUnderRootURL:
                   [NSURL fileURLWithPath:root isDirectory:YES]],
           "store-partial-quarantine: remnant is reported as deletable");
  result = [LFHostDiagnosticsStore
      deleteAllBundlesUnderRootURL:[NSURL fileURLWithPath:root
                                               isDirectory:YES]];
  LF_CHECK([result[@"removed"] unsignedIntegerValue] == 1U,
           "store-partial-quarantine: retry swept the remnant");
  LF_CHECK([result[@"failed"] unsignedIntegerValue] == 0U,
           "store-partial-quarantine: retry reported no failure");
  LF_CHECK(!lf_test_exists(root),
           "store-partial-quarantine: retry removed the empty root");
  return YES;
}

static BOOL lf_test_store_absent_and_empty(NSString *parent) {
  NSString *absent = [parent stringByAppendingPathComponent:@"store-absent"];
  const NSUInteger removed = [LFHostDiagnosticsStore
      pruneRootURL:[NSURL fileURLWithPath:absent isDirectory:YES]
      leavingAtMost:9U
        protecting:nil];
  LF_CHECK(removed == 0U, "store-absent: no removal");
  LF_CHECK(!lf_test_exists(absent), "store-absent: root was not created");
  NSString *empty = lf_test_store_root(parent, @"store-empty");
  LF_CHECK(empty != nil, "store-empty: root");
  LF_CHECK([LFHostDiagnosticsStore
               pruneRootURL:[NSURL fileURLWithPath:empty isDirectory:YES]
               leavingAtMost:9U
                 protecting:nil] == 0U,
           "store-empty: no removal");
  LF_CHECK(lf_test_dir_entries(empty).count == 0U,
           "store-empty: root stays empty");
  return YES;
}

static BOOL lf_test_store_malformed_manifest(NSString *parent) {
  NSString *root = lf_test_store_root(parent, @"store-malformed");
  LF_CHECK(root != nil, "store-malformed: root");
  NSString *finalized =
      lf_test_store_bundle(root, @"2026-01-01T00-00-01",
                           @"{\"status\":\"complete\"}", NO);
  NSString *malformed =
      lf_test_store_bundle(root, @"2026-01-01T00-00-02", @"not-json", NO);
  LF_CHECK(finalized != nil && malformed != nil,
           "store-malformed: bundles");
  const NSUInteger removed = [LFHostDiagnosticsStore
      pruneRootURL:[NSURL fileURLWithPath:root isDirectory:YES]
      leavingAtMost:1U
        protecting:nil];
  LF_CHECK(removed == 1U, "store-malformed: removed the finalized bundle");
  LF_CHECK(!lf_test_exists(finalized),
           "store-malformed: finalized bundle removed first");
  LF_CHECK(lf_test_exists(malformed),
           "store-malformed: malformed manifest kept as incomplete");
  LF_CHECK(![LFHostDiagnosticsStore
               bundleURLIsFinalized:[NSURL fileURLWithPath:malformed
                                                isDirectory:YES]],
           "store-malformed: malformed manifest is not finalized");
  return YES;
}

static BOOL lf_test_store_non_bundle_preservation(NSString *parent) {
  NSString *root = lf_test_store_root(parent, @"store-nonbundle");
  LF_CHECK(root != nil, "store-nonbundle: root");
  NSString *bundle =
      lf_test_store_bundle(root, @"2026-01-01T00-00-01",
                           @"{\"status\":\"complete\"}", NO);
  LF_CHECK(bundle != nil, "store-nonbundle: bundle");
  LF_CHECK(lf_test_write_private_file(
               [root stringByAppendingPathComponent:@"notes.txt"],
               lf_test_data(@"keep\n")),
           "store-nonbundle: plain file");
  NSString *privateDir = [root stringByAppendingPathComponent:@"not-a-bundle"];
  LF_CHECK(mkdir(privateDir.fileSystemRepresentation, 0700) == 0,
           "store-nonbundle: private non-bundle dir");
  LF_CHECK(chmod(privateDir.fileSystemRepresentation, 0700) == 0,
           "store-nonbundle: private non-bundle mode");
  NSString *openDir = [root stringByAppendingPathComponent:@"open-bundle"];
  LF_CHECK(mkdir(openDir.fileSystemRepresentation, 0700) == 0,
           "store-nonbundle: group-readable bundle dir");
  LF_CHECK(lf_test_write_private_file(
               [openDir stringByAppendingPathComponent:@"manifest.json"],
               lf_test_data(@"{\"status\":\"complete\"}")),
           "store-nonbundle: group-readable manifest");
  LF_CHECK(chmod(openDir.fileSystemRepresentation, 0755) == 0,
           "store-nonbundle: widen bundle dir mode");
  NSArray<NSURL *> *enumerated = [LFHostDiagnosticsStore
      bundleURLsUnderRootURL:[NSURL fileURLWithPath:root isDirectory:YES]];
  LF_CHECK(enumerated.count == 1U,
           "store-nonbundle: only the private bundle is enumerated");
  const NSUInteger removed = [LFHostDiagnosticsStore
      pruneRootURL:[NSURL fileURLWithPath:root isDirectory:YES]
      leavingAtMost:0U
        protecting:nil];
  LF_CHECK(removed == 1U, "store-nonbundle: removed the one bundle");
  LF_CHECK(!lf_test_exists(bundle), "store-nonbundle: bundle removed");
  LF_CHECK(lf_test_exists([root stringByAppendingPathComponent:@"notes.txt"]),
           "store-nonbundle: plain file survives");
  LF_CHECK(lf_test_exists(privateDir),
           "store-nonbundle: private non-bundle dir survives");
  LF_CHECK(lf_test_exists(openDir),
           "store-nonbundle: non-private dir survives");
  return YES;
}

static BOOL lf_test_store_classification(NSString *parent) {
  NSString *root = lf_test_store_root(parent, @"store-classify");
  LF_CHECK(root != nil, "store-classify: root");
  NSString *complete =
      lf_test_store_bundle(root, @"2026-01-01T00-00-01",
                           @"{\"status\":\"complete\"}", NO);
  NSString *stopped =
      lf_test_store_bundle(root, @"2026-01-01T00-00-02",
                           @"{\"status\":\"stopped-at-limit\"}", NO);
  NSString *recording =
      lf_test_store_bundle(root, @"2026-01-01T00-00-03",
                           @"{\"status\":\"recording\"}", YES);
  NSString *mixed =
      lf_test_store_bundle(root, @"2026-01-01T00-00-04",
                           @"{\"status\":\"complete\"}", YES);
  LF_CHECK(complete != nil && stopped != nil && recording != nil &&
               mixed != nil,
           "store-classify: bundles");
  LF_CHECK([LFHostDiagnosticsStore
               bundleURLIsFinalized:[NSURL fileURLWithPath:complete
                                                isDirectory:YES]],
           "store-classify: complete is finalized");
  LF_CHECK([LFHostDiagnosticsStore
               bundleURLIsFinalized:[NSURL fileURLWithPath:stopped
                                                isDirectory:YES]],
           "store-classify: stopped-at-limit is finalized");
  LF_CHECK(![LFHostDiagnosticsStore
               bundleURLIsFinalized:[NSURL fileURLWithPath:recording
                                                isDirectory:YES]],
           "store-classify: recording is incomplete");
  LF_CHECK(![LFHostDiagnosticsStore
               bundleURLIsFinalized:[NSURL fileURLWithPath:mixed
                                                isDirectory:YES]],
           "store-classify: INCOMPLETE forces incomplete");
  NSArray<NSURL *> *sorted = [LFHostDiagnosticsStore
      bundleURLsUnderRootURL:[NSURL fileURLWithPath:root isDirectory:YES]];
  LF_CHECK(sorted.count == 4U, "store-classify: enumeration count");
  LF_CHECK([sorted.firstObject.lastPathComponent
               isEqualToString:@"2026-01-01T00-00-01"],
           "store-classify: enumeration is oldest-first");
  return YES;
}

static BOOL lf_test_store_delete_all(NSString *parent) {
  /* Full removal: every bundle, finalized and incomplete, with an exact byte
     total and the incomplete count, followed by the now-empty root. */
  NSString *root = lf_test_store_root(parent, @"store-delete-full");
  LF_CHECK(root != nil, "store-delete-full: root");
  NSString *first =
      lf_test_store_bundle(root, @"2026-01-01T00-00-01",
                           @"{\"status\":\"complete\"}", NO);
  NSString *second =
      lf_test_store_bundle(root, @"2026-01-01T00-00-02",
                           @"{\"status\":\"complete\"}", NO);
  NSString *incomplete =
      lf_test_store_bundle(root, @"2026-01-01T00-00-03",
                           @"{\"status\":\"recording\"}", YES);
  LF_CHECK(first != nil && second != nil && incomplete != nil,
           "store-delete-full: bundles");
  unsigned long long expectedBytes = 0U;
  for (NSString *bundle in @[ first, second, incomplete ]) {
    expectedBytes += [LFHostDiagnosticsStore
        regularFileByteTotalUnderBundleURLForTesting:
            [NSURL fileURLWithPath:bundle isDirectory:YES]];
  }
  NSDictionary<NSString *, id> *result = [LFHostDiagnosticsStore
      deleteAllBundlesUnderRootURL:[NSURL fileURLWithPath:root
                                               isDirectory:YES]];
  LF_CHECK([result[@"removed"] unsignedIntegerValue] == 3U,
           "store-delete-full: removed all bundles");
  LF_CHECK([result[@"failed"] unsignedIntegerValue] == 0U,
           "store-delete-full: no failures");
  LF_CHECK([result[@"incomplete_removed"] unsignedIntegerValue] == 1U,
           "store-delete-full: incomplete count");
  LF_CHECK([result[@"bytes"] unsignedLongLongValue] == expectedBytes,
           "store-delete-full: exact byte total");
  LF_CHECK(!lf_test_exists(root), "store-delete-full: empty root removed");

  /* Partial failure: a forced failure leaves the named bundle in place and its
     bytes out of the total, and the non-empty root survives. */
  NSString *partialRoot = lf_test_store_root(parent, @"store-delete-partial");
  LF_CHECK(partialRoot != nil, "store-delete-partial: root");
  NSString *failed =
      lf_test_store_bundle(partialRoot, @"fail-bundle",
                           @"{\"status\":\"complete\"}", NO);
  NSString *succeeded =
      lf_test_store_bundle(partialRoot, @"ok-bundle",
                           @"{\"status\":\"complete\"}", NO);
  LF_CHECK(failed != nil && succeeded != nil, "store-delete-partial: bundles");
  const unsigned long long succeededBytes = [LFHostDiagnosticsStore
      regularFileByteTotalUnderBundleURLForTesting:
          [NSURL fileURLWithPath:succeeded isDirectory:YES]];
  [LFHostDiagnosticsStore
      setDeleteFailureBundleNamesForTesting:
          [NSSet setWithObject:@"fail-bundle"]];
  result = [LFHostDiagnosticsStore
      deleteAllBundlesUnderRootURL:
          [NSURL fileURLWithPath:partialRoot isDirectory:YES]];
  [LFHostDiagnosticsStore setDeleteFailureBundleNamesForTesting:nil];
  LF_CHECK([result[@"removed"] unsignedIntegerValue] == 1U,
           "store-delete-partial: removed the healthy bundle");
  LF_CHECK([result[@"failed"] unsignedIntegerValue] == 1U,
           "store-delete-partial: counted the failed bundle");
  LF_CHECK([result[@"bytes"] unsignedLongLongValue] == succeededBytes,
           "store-delete-partial: bytes exclude the failed bundle");
  LF_CHECK(lf_test_exists(failed),
           "store-delete-partial: failed bundle remains");
  LF_CHECK(!lf_test_exists(succeeded),
           "store-delete-partial: healthy bundle removed");
  LF_CHECK(lf_test_exists(partialRoot),
           "store-delete-partial: non-empty root remains");

  /* A symlink inside a bundle is unlinked as a link; its outside target is
     never followed or modified. */
  NSString *symlinkRoot = lf_test_store_root(parent, @"store-delete-symlink");
  LF_CHECK(symlinkRoot != nil, "store-delete-symlink: root");
  NSString *symlinkBundle =
      lf_test_store_bundle(symlinkRoot, @"2026-01-01T00-00-01",
                           @"{\"status\":\"complete\"}", NO);
  NSString *outside =
      [parent stringByAppendingPathComponent:@"delete-outside-target.txt"];
  LF_CHECK(symlinkBundle != nil, "store-delete-symlink: bundle");
  LF_CHECK(lf_test_write_private_file(outside, lf_test_data(@"outside\n")),
           "store-delete-symlink: outside target");
  LF_CHECK(symlink(outside.fileSystemRepresentation,
                   [symlinkBundle stringByAppendingPathComponent:@"link"]
                       .fileSystemRepresentation) == 0,
           "store-delete-symlink: link created");
  result = [LFHostDiagnosticsStore
      deleteAllBundlesUnderRootURL:[NSURL fileURLWithPath:symlinkRoot
                                               isDirectory:YES]];
  LF_CHECK([result[@"removed"] unsignedIntegerValue] == 1U,
           "store-delete-symlink: bundle removed");
  LF_CHECK(lf_test_exists(outside),
           "store-delete-symlink: outside target survives");
  LF_CHECK([[NSData dataWithContentsOfFile:outside]
               isEqualToData:lf_test_data(@"outside\n")],
           "store-delete-symlink: outside target unchanged");

  /* A non-bundle file and a private non-bundle directory survive and keep the
     root in place. */
  NSString *nonBundleRoot = lf_test_store_root(parent, @"store-delete-nonbundle");
  LF_CHECK(nonBundleRoot != nil, "store-delete-nonbundle: root");
  LF_CHECK(lf_test_store_bundle(nonBundleRoot, @"2026-01-01T00-00-01",
                                @"{\"status\":\"complete\"}", NO) != nil,
           "store-delete-nonbundle: bundle");
  NSString *notesPath =
      [nonBundleRoot stringByAppendingPathComponent:@"notes.txt"];
  LF_CHECK(lf_test_write_private_file(notesPath, lf_test_data(@"keep\n")),
           "store-delete-nonbundle: plain file");
  NSString *privateDir =
      [nonBundleRoot stringByAppendingPathComponent:@"not-a-bundle"];
  LF_CHECK(mkdir(privateDir.fileSystemRepresentation, 0700) == 0,
           "store-delete-nonbundle: private non-bundle dir");
  (void)chmod(privateDir.fileSystemRepresentation, 0700);
  result = [LFHostDiagnosticsStore
      deleteAllBundlesUnderRootURL:[NSURL fileURLWithPath:nonBundleRoot
                                               isDirectory:YES]];
  LF_CHECK([result[@"removed"] unsignedIntegerValue] == 1U,
           "store-delete-nonbundle: bundle removed");
  LF_CHECK(lf_test_exists(notesPath),
           "store-delete-nonbundle: plain file survives");
  LF_CHECK(lf_test_exists(privateDir),
           "store-delete-nonbundle: private non-bundle dir survives");
  LF_CHECK(lf_test_exists(nonBundleRoot),
           "store-delete-nonbundle: non-empty root remains");

  /* A hidden partial-delete quarantine is swept by delete-all so a retry
     removes the remnant and can then remove the now-empty root. */
  NSString *hiddenRoot = lf_test_store_root(parent, @"store-delete-hidden");
  LF_CHECK(hiddenRoot != nil, "store-delete-hidden: root");
  LF_CHECK(lf_test_store_bundle(hiddenRoot, @"2026-01-01T00-00-01",
                                @"{\"status\":\"complete\"}", NO) != nil,
           "store-delete-hidden: bundle");
  NSString *hiddenDir =
      [hiddenRoot stringByAppendingPathComponent:@".leftover.prune.1.1"];
  LF_CHECK(mkdir(hiddenDir.fileSystemRepresentation, 0700) == 0,
           "store-delete-hidden: hidden quarantine dir");
  (void)chmod(hiddenDir.fileSystemRepresentation, 0700);
  result = [LFHostDiagnosticsStore
      deleteAllBundlesUnderRootURL:[NSURL fileURLWithPath:hiddenRoot
                                               isDirectory:YES]];
  LF_CHECK([result[@"removed"] unsignedIntegerValue] == 2U,
           "store-delete-hidden: bundle and quarantine removed");
  LF_CHECK(!lf_test_exists(hiddenDir),
           "store-delete-hidden: hidden quarantine swept");
  LF_CHECK(!lf_test_exists(hiddenRoot),
           "store-delete-hidden: empty root removed after the sweep");
  return YES;
}

static BOOL lf_test_store_delete_all_many_entries(NSString *parent) {
  /* Delete-all must enumerate and remove every bundle, not stop at the old
     100-entry readdir cap. */
  NSString *root = lf_test_store_root(parent, @"store-delete-many");
  LF_CHECK(root != nil, "store-delete-many: root");
  const NSUInteger count = 105U;
  for (NSUInteger index = 0U; index < count; ++index) {
    NSString *name = [NSString
        stringWithFormat:@"2026-01-01T00-%02lu-00", (unsigned long)index];
    LF_CHECK(lf_test_store_bundle(root, name, @"{\"status\":\"complete\"}",
                                  NO) != nil,
             "store-delete-many: bundle");
  }
  NSArray<NSURL *> *enumerated = [LFHostDiagnosticsStore
      bundleURLsUnderRootURL:[NSURL fileURLWithPath:root isDirectory:YES]];
  LF_CHECK(enumerated.count == count,
           "store-delete-many: enumeration is not capped");
  NSDictionary<NSString *, id> *result = [LFHostDiagnosticsStore
      deleteAllBundlesUnderRootURL:[NSURL fileURLWithPath:root
                                               isDirectory:YES]];
  LF_CHECK([result[@"removed"] unsignedIntegerValue] == count,
           "store-delete-many: removed every bundle");
  LF_CHECK([result[@"failed"] unsignedIntegerValue] == 0U,
           "store-delete-many: no failures");
  LF_CHECK(!lf_test_exists(root), "store-delete-many: empty root removed");
  return YES;
}

static BOOL lf_test_store_matrix(NSString *root) {
  return lf_test_store_finalized_before_incomplete(root) &&
         lf_test_store_incomplete_after_finalized(root) &&
         lf_test_store_protection(root) &&
         lf_test_store_deletion_failure(root) &&
         lf_test_store_partial_delete_quarantine(root) &&
         lf_test_store_absent_and_empty(root) &&
         lf_test_store_malformed_manifest(root) &&
         lf_test_store_non_bundle_preservation(root) &&
         lf_test_store_classification(root) &&
         lf_test_store_delete_all(root) &&
         lf_test_store_delete_all_many_entries(root);
}

static BOOL lf_test_export_new_folder(NSString *root) {
  NSData *text = lf_test_data(@"report text\n");
  NSData *json = lf_test_data(@"{\"kind\":\"capture\"}\n");
  NSString *bundle = lf_test_export_bundle(root, @"export-bundle-new", text,
                                           json);
  LF_CHECK(bundle != nil, "export: new bundle fixture");
  NSString *destination = [root stringByAppendingPathComponent:@"saved-new"];
  NSError *error = nil;
  LF_CHECK([LFSupportReportExport
               publishReportPairFromBundleURL:
                   [NSURL fileURLWithPath:bundle isDirectory:YES]
                                 toFolderURL:
                                     [NSURL fileURLWithPath:destination
                                                isDirectory:YES]
                                       error:&error],
           "export: new folder publish");
  LF_CHECK(lf_test_dir_entries(destination).count == 2U,
           "export: new folder has exactly report.txt and report.json");
  NSData *savedText = [NSData
      dataWithContentsOfFile:
          [destination stringByAppendingPathComponent:@"report.txt"]];
  NSData *savedJSON = [NSData
      dataWithContentsOfFile:
          [destination stringByAppendingPathComponent:@"report.json"]];
  LF_CHECK([savedText isEqualToData:text], "export: new text bytes identical");
  LF_CHECK([savedJSON isEqualToData:json], "export: new json bytes identical");
  LF_CHECK(lf_test_mode(destination) == 0700,
           "export: new folder is private 0700");
  LF_CHECK(lf_test_mode([destination stringByAppendingPathComponent:@"report.txt"]) ==
               0600,
           "export: new report file is private 0600");
  for (NSString *entry in lf_test_dir_entries(root)) {
    LF_CHECK(![entry hasPrefix:@"."], "export: no staging entry remains");
  }
  return YES;
}

static BOOL lf_test_export_existing_folder(NSString *root) {
  NSData *text = lf_test_data(@"new report text\n");
  NSData *json = lf_test_data(@"{\"kind\":\"capture\",\"n\":2}\n");
  NSString *bundle = lf_test_export_bundle(root, @"export-bundle-existing",
                                           text, json);
  LF_CHECK(bundle != nil, "export: existing bundle fixture");
  NSString *destination =
      [root stringByAppendingPathComponent:@"saved-existing"];
  LF_CHECK(mkdir(destination.fileSystemRepresentation, 0700) == 0,
           "export: existing destination");
  (void)chmod(destination.fileSystemRepresentation, 0700);
  LF_CHECK(lf_test_write_private_file(
               [destination stringByAppendingPathComponent:@"report.txt"],
               lf_test_data(@"stale text\n")),
           "export: stale text");
  LF_CHECK(lf_test_write_private_file(
               [destination stringByAppendingPathComponent:@"report.json"],
               lf_test_data(@"{}\n")),
           "export: stale json");
  LF_CHECK(lf_test_write_private_file(
               [destination stringByAppendingPathComponent:@"keep.txt"],
               lf_test_data(@"unrelated\n")),
           "export: unrelated file");
  NSError *error = nil;
  LF_CHECK([LFSupportReportExport
               publishReportPairFromBundleURL:
                   [NSURL fileURLWithPath:bundle isDirectory:YES]
                                 toFolderURL:
                                     [NSURL fileURLWithPath:destination
                                                isDirectory:YES]
                                       error:&error],
           "export: existing folder publish");
  NSSet<NSString *> *entries =
      [NSSet setWithArray:lf_test_dir_entries(destination)];
  LF_CHECK(([entries isEqualToSet:
                         [NSSet setWithArray:@[
                           @"report.txt", @"report.json", @"keep.txt"
                         ]]]),
           "export: existing folder entry set is exact");
  LF_CHECK([[NSData dataWithContentsOfFile:
                         [destination stringByAppendingPathComponent:@"report.txt"]]
               isEqualToData:text],
           "export: existing text replaced");
  LF_CHECK([[NSData dataWithContentsOfFile:
                         [destination stringByAppendingPathComponent:@"report.json"]]
               isEqualToData:json],
           "export: existing json replaced");
  LF_CHECK([[NSData dataWithContentsOfFile:
                         [destination stringByAppendingPathComponent:@"keep.txt"]]
               isEqualToData:lf_test_data(@"unrelated\n")],
           "export: unrelated file untouched");
  return YES;
}

static BOOL lf_test_export_symlink_destination(NSString *root) {
  NSData *text = lf_test_data(@"text\n");
  NSData *json = lf_test_data(@"{}\n");
  NSString *bundle = lf_test_export_bundle(root, @"export-bundle-symlink",
                                           text, json);
  LF_CHECK(bundle != nil, "export: symlink bundle fixture");
  NSString *real = [root stringByAppendingPathComponent:@"real-folder"];
  LF_CHECK(mkdir(real.fileSystemRepresentation, 0700) == 0,
           "export: symlink real folder");
  NSString *link = [root stringByAppendingPathComponent:@"link-folder"];
  LF_CHECK(symlink(real.fileSystemRepresentation, link.fileSystemRepresentation) ==
               0,
           "export: symlink destination created");
  NSError *error = nil;
  LF_CHECK(![LFSupportReportExport
                publishReportPairFromBundleURL:
                    [NSURL fileURLWithPath:bundle isDirectory:YES]
                                  toFolderURL:
                                      [NSURL fileURLWithPath:link
                                                 isDirectory:YES]
                                        error:&error],
           "export: symlink destination rejected");
  LF_CHECK(lf_test_dir_entries(real).count == 0U,
           "export: symlink target received no write");
  return YES;
}

static BOOL lf_test_export_regular_file_destination(NSString *root) {
  NSData *text = lf_test_data(@"text\n");
  NSData *json = lf_test_data(@"{}\n");
  NSString *bundle = lf_test_export_bundle(root, @"export-bundle-file", text,
                                           json);
  LF_CHECK(bundle != nil, "export: regular-file bundle fixture");
  NSString *destination = [root stringByAppendingPathComponent:@"file-target"];
  LF_CHECK(lf_test_write_private_file(destination, lf_test_data(@"original\n")),
           "export: regular file destination created");
  NSError *error = nil;
  LF_CHECK(![LFSupportReportExport
                publishReportPairFromBundleURL:
                    [NSURL fileURLWithPath:bundle isDirectory:YES]
                                  toFolderURL:
                                      [NSURL fileURLWithPath:destination
                                                 isDirectory:YES]
                                        error:&error],
           "export: regular-file destination rejected");
  LF_CHECK([[NSData dataWithContentsOfFile:destination]
               isEqualToData:lf_test_data(@"original\n")],
           "export: regular-file destination untouched");
  return YES;
}

static BOOL lf_test_export_symlinked_final_file(NSString *root) {
  NSData *text = lf_test_data(@"text\n");
  NSData *json = lf_test_data(@"{}\n");
  NSString *bundle = lf_test_export_bundle(root, @"export-bundle-final-link",
                                           text, json);
  LF_CHECK(bundle != nil, "export: final-link bundle fixture");
  NSString *destination =
      [root stringByAppendingPathComponent:@"saved-final-link"];
  LF_CHECK(mkdir(destination.fileSystemRepresentation, 0700) == 0,
           "export: final-link destination");
  (void)chmod(destination.fileSystemRepresentation, 0700);
  NSString *outside = [root stringByAppendingPathComponent:@"outside.txt"];
  LF_CHECK(lf_test_write_private_file(outside, lf_test_data(@"outside\n")),
           "export: outside target");
  NSString *finalPath =
      [destination stringByAppendingPathComponent:@"report.txt"];
  LF_CHECK(symlink(outside.fileSystemRepresentation,
                   finalPath.fileSystemRepresentation) == 0,
           "export: final symlink created");
  NSError *error = nil;
  LF_CHECK(![LFSupportReportExport
                publishReportPairFromBundleURL:
                    [NSURL fileURLWithPath:bundle isDirectory:YES]
                                  toFolderURL:
                                      [NSURL fileURLWithPath:destination
                                                 isDirectory:YES]
                                        error:&error],
           "export: symlinked final file rejected");
  LF_CHECK([[NSData dataWithContentsOfFile:outside]
               isEqualToData:lf_test_data(@"outside\n")],
           "export: symlink target untouched");
  struct stat info = {0};
  LF_CHECK(lstat(finalPath.fileSystemRepresentation, &info) == 0 &&
               S_ISLNK(info.st_mode),
           "export: final symlink remains a symlink");
  return YES;
}

static BOOL lf_test_export_forced_failure(NSString *root) {
  NSData *text = lf_test_data(@"new text\n");
  NSData *json = lf_test_data(@"{\"n\":2}\n");
  NSString *bundle = lf_test_export_bundle(root, @"export-bundle-failure",
                                           text, json);
  LF_CHECK(bundle != nil, "export: failure bundle fixture");
  NSString *destination =
      [root stringByAppendingPathComponent:@"saved-failure"];
  LF_CHECK(mkdir(destination.fileSystemRepresentation, 0700) == 0,
           "export: failure destination");
  (void)chmod(destination.fileSystemRepresentation, 0700);
  NSData *priorText = lf_test_data(@"prior text\n");
  NSData *priorJSON = lf_test_data(@"{\"prior\":1}\n");
  LF_CHECK(lf_test_write_private_file(
               [destination stringByAppendingPathComponent:@"report.txt"],
               priorText),
           "export: prior text");
  LF_CHECK(lf_test_write_private_file(
               [destination stringByAppendingPathComponent:@"report.json"],
               priorJSON),
           "export: prior json");
  LF_CHECK(lf_test_write_private_file(
               [destination stringByAppendingPathComponent:@"keep.txt"],
               lf_test_data(@"unrelated\n")),
           "export: failure unrelated file");
  [LFSupportReportExport
      setPublishFailureStageForTesting:
          LFSupportReportExportFailureStageAfterFirstStagedFile];
  NSError *error = nil;
  LF_CHECK(![LFSupportReportExport
                publishReportPairFromBundleURL:
                    [NSURL fileURLWithPath:bundle isDirectory:YES]
                                  toFolderURL:
                                      [NSURL fileURLWithPath:destination
                                                 isDirectory:YES]
                                        error:&error],
           "export: forced failure reports failure");
  NSSet<NSString *> *entries =
      [NSSet setWithArray:lf_test_dir_entries(destination)];
  LF_CHECK(([entries isEqualToSet:
                         [NSSet setWithArray:@[
                           @"report.txt", @"report.json", @"keep.txt"
                         ]]]),
           "export: forced failure leaves no staged or backup entry");
  LF_CHECK([[NSData dataWithContentsOfFile:
                         [destination stringByAppendingPathComponent:@"report.txt"]]
               isEqualToData:priorText],
           "export: forced failure preserves the prior text");
  LF_CHECK([[NSData dataWithContentsOfFile:
                         [destination stringByAppendingPathComponent:@"report.json"]]
               isEqualToData:priorJSON],
           "export: forced failure preserves the prior json");
  /* A new-folder failure leaves no destination folder at all. */
  NSString *fresh = [root stringByAppendingPathComponent:@"saved-failure-new"];
  [LFSupportReportExport
      setPublishFailureStageForTesting:
          LFSupportReportExportFailureStageAfterFirstStagedFile];
  NSError *freshError = nil;
  LF_CHECK(![LFSupportReportExport
                publishReportPairFromBundleURL:
                    [NSURL fileURLWithPath:bundle isDirectory:YES]
                                  toFolderURL:
                                      [NSURL fileURLWithPath:fresh
                                                 isDirectory:YES]
                                        error:&freshError],
           "export: new-folder forced failure reports failure");
  LF_CHECK(!lf_test_exists(fresh),
           "export: new-folder forced failure creates no destination");
  for (NSString *entry in lf_test_dir_entries(root)) {
    LF_CHECK(![entry hasPrefix:@"."], "export: no staging entry after failure");
  }
  return YES;
}

static BOOL lf_test_export_pair_readability(NSString *root) {
  NSData *text = lf_test_data(@"text\n");
  NSData *json = lf_test_data(@"{}\n");
  NSString *bundle = lf_test_export_bundle(root, @"export-bundle-readable",
                                           text, json);
  LF_CHECK(bundle != nil, "export: readable bundle fixture");
  NSURL *bundleURL = [NSURL fileURLWithPath:bundle isDirectory:YES];
  LF_CHECK([LFSupportReportExport reportPairIsReadableInBundleURL:bundleURL],
           "export: both readable files accepted");
  LF_CHECK([LFSupportReportExport reportPairURLsInBundleURL:bundleURL].count ==
               2U,
           "export: readable pair returns two URLs");
  LF_CHECK(![LFSupportReportExport reportPairIsReadableInBundleURL:nil],
           "export: nil bundle is not readable");
  NSString *textPath = [bundle stringByAppendingPathComponent:@"report.txt"];
  NSString *jsonPath = [bundle stringByAppendingPathComponent:@"report.json"];
  LF_CHECK(unlink(jsonPath.fileSystemRepresentation) == 0,
           "export: remove report.json");
  LF_CHECK(![LFSupportReportExport reportPairIsReadableInBundleURL:bundleURL],
           "export: one missing file disables the pair");
  LF_CHECK([LFSupportReportExport reportPairURLsInBundleURL:bundleURL] == nil,
           "export: one missing file returns nil URLs");
  LF_CHECK(lf_test_write_private_file(jsonPath, json), "export: restore json");
  LF_CHECK(unlink(textPath.fileSystemRepresentation) == 0,
           "export: remove report.txt");
  LF_CHECK(![LFSupportReportExport reportPairIsReadableInBundleURL:bundleURL],
           "export: missing report.txt disables the pair");
  LF_CHECK(lf_test_write_private_file(textPath, text), "export: restore text");
  LF_CHECK(chmod(jsonPath.fileSystemRepresentation, 0644) == 0,
           "export: make report.json group-readable");
  LF_CHECK(![LFSupportReportExport reportPairIsReadableInBundleURL:bundleURL],
           "export: group-readable file disables the pair");
  (void)chmod(jsonPath.fileSystemRepresentation, 0600);
  LF_CHECK([LFSupportReportExport reportPairIsReadableInBundleURL:bundleURL],
           "export: restored private pair is readable");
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
            lf_test_failure_basic(root) &&
            lf_test_failure_ring(root) &&
            lf_test_failure_message_redaction(root) &&
            lf_test_failure_rejects(root) &&
            lf_test_report_timing(root) &&
            lf_test_report_tail(root) &&
            lf_test_failure_empty_report(root) &&
            lf_test_report_write_failure_capture(root) &&
            lf_test_report_write_failure_capture_midpair(root) &&
            lf_test_report_write_failure_failure(root) &&
            lf_test_report_write_failure_failure_midpair(root) &&
            lf_test_root_override(root) &&
            lf_test_observer_idle() &&
            lf_test_export_new_folder(root) &&
            lf_test_export_existing_folder(root) &&
            lf_test_export_symlink_destination(root) &&
            lf_test_export_regular_file_destination(root) &&
            lf_test_export_symlinked_final_file(root) &&
            lf_test_export_forced_failure(root) &&
            lf_test_export_pair_readability(root) &&
            lf_test_store_matrix(root) &&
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
