/* SPDX-License-Identifier: MIT */

#import <AppKit/AppKit.h>
#import <CoreGraphics/CoreGraphics.h>
#import <Foundation/Foundation.h>

#include <stdio.h>
#include <poll.h>
#include <signal.h>
#include <stdlib.h>
#include <string.h>

static BOOL lf_process_has_window(pid_t pid, NSString *readyTitle,
                                  BOOL *expectedWindowVisible) {
  if (expectedWindowVisible != NULL) {
    *expectedWindowVisible = NO;
  }
  CFArrayRef windows = CGWindowListCopyWindowInfo(
      kCGWindowListOptionOnScreenOnly | kCGWindowListExcludeDesktopElements,
      kCGNullWindowID);
  if (windows == NULL) {
    return NO;
  }
  BOOL foundWindow = NO;
  for (NSDictionary *window in (__bridge NSArray *)windows) {
    NSNumber *owner = window[(id)kCGWindowOwnerPID];
    NSNumber *layer = window[(id)kCGWindowLayer];
    if (owner.intValue != pid || layer.integerValue != 0) {
      continue;
    }
    foundWindow = YES;
    NSString *name = window[(id)kCGWindowName];
    if (expectedWindowVisible != NULL) {
      const BOOL matches = readyTitle != nil
          ? [name isEqualToString:readyTitle]
          : ([name localizedCaseInsensitiveContainsString:@"open"] ||
             [name localizedCaseInsensitiveContainsString:@"choose a file"]);
      if (matches) {
        *expectedWindowVisible = YES;
      }
    }
  }
  CFRelease(windows);
  return foundWindow;
}

static BOOL lf_same_bundle_path(NSURL *candidate, NSURL *expected) {
  if (candidate == nil || expected == nil) {
    return NO;
  }
  NSString *candidatePath = candidate.URLByResolvingSymlinksInPath
                                .URLByStandardizingPath.path;
  NSString *expectedPath = expected.URLByResolvingSymlinksInPath
                               .URLByStandardizingPath.path;
  return candidatePath != nil && expectedPath != nil &&
         [candidatePath isEqualToString:expectedPath];
}

static void lf_run_loop_for(double seconds) {
  NSDate *limit = [NSDate dateWithTimeIntervalSinceNow:seconds];
  while ([limit timeIntervalSinceNow] > 0.0) {
    (void)CFRunLoopRunInMode(kCFRunLoopDefaultMode, 0.02, true);
    (void)poll(NULL, 0U, 20);
  }
}

static BOOL lf_stop_exact_application(NSRunningApplication *application,
                                      pid_t expectedPID,
                                      NSString *expectedBundleIdentifier,
                                      NSURL *expectedBundleURL) {
  if (application == nil || application.isTerminated) {
    return YES;
  }
  if (expectedPID <= 0 || application.processIdentifier != expectedPID ||
      ![application.bundleIdentifier
          isEqualToString:expectedBundleIdentifier] ||
      !lf_same_bundle_path(application.bundleURL, expectedBundleURL)) {
    return NO;
  }
  (void)[application terminate];
  NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:5.0];
  while (!application.isTerminated && [deadline timeIntervalSinceNow] > 0.0) {
    lf_run_loop_for(0.05);
  }
  if (!application.isTerminated) {
    (void)[application forceTerminate];
    deadline = [NSDate dateWithTimeIntervalSinceNow:5.0];
    while (!application.isTerminated &&
           [deadline timeIntervalSinceNow] > 0.0) {
      lf_run_loop_for(0.05);
    }
  }
  return application.isTerminated;
}

static BOOL lf_run_argument_probe(NSString *executable,
                                  NSArray<NSString *> *arguments,
                                  NSArray<NSString *> *privatePaths) {
  NSTask *task = [[NSTask alloc] init];
  NSPipe *standardOutput = [NSPipe pipe];
  NSPipe *standardError = [NSPipe pipe];
  task.executableURL = [NSURL fileURLWithPath:executable];
  task.arguments = arguments;
  task.standardOutput = standardOutput;
  task.standardError = standardError;
  NSError *launchError = nil;
  if (![task launchAndReturnError:&launchError]) {
    return NO;
  }

  NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:4.0];
  while (task.isRunning && [deadline timeIntervalSinceNow] > 0.0) {
    (void)CFRunLoopRunInMode(kCFRunLoopDefaultMode, 0.02, true);
    (void)poll(NULL, 0U, 20);
  }
  const BOOL completed = !task.isRunning;
  if (!completed) {
    [task terminate];
    NSDate *terminationDeadline = [NSDate dateWithTimeIntervalSinceNow:2.0];
    while (task.isRunning &&
           [terminationDeadline timeIntervalSinceNow] > 0.0) {
      (void)CFRunLoopRunInMode(kCFRunLoopDefaultMode, 0.02, true);
      (void)poll(NULL, 0U, 20);
    }
  }
  if (task.isRunning) {
    (void)kill(task.processIdentifier, SIGKILL);
    NSDate *killDeadline = [NSDate dateWithTimeIntervalSinceNow:2.0];
    while (task.isRunning && [killDeadline timeIntervalSinceNow] > 0.0) {
      (void)CFRunLoopRunInMode(kCFRunLoopDefaultMode, 0.02, true);
      (void)poll(NULL, 0U, 20);
    }
  }

  NSData *stdoutBytes = [[standardOutput.fileHandleForReading readDataToEndOfFile] copy];
  NSData *stderrBytes = [[standardError.fileHandleForReading readDataToEndOfFile] copy];
  NSMutableData *combined = [stdoutBytes mutableCopy];
  [combined appendData:stderrBytes];
  NSString *stderrText = [[NSString alloc] initWithData:stderrBytes
                                              encoding:NSUTF8StringEncoding];
  BOOL leaksPath = NO;
  BOOL noSideEffects = YES;
  for (NSString *privatePath in privatePaths) {
    NSData *privateBytes = [privatePath dataUsingEncoding:NSUTF8StringEncoding];
    if (privateBytes != nil &&
        [combined rangeOfData:privateBytes
                      options:0U
                        range:NSMakeRange(0U, combined.length)].location != NSNotFound) {
      leaksPath = YES;
    }
    if ([[NSFileManager defaultManager] fileExistsAtPath:privatePath]) {
      noSideEffects = NO;
    }
  }
  const BOOL genericRejection =
      [stderrText isEqualToString:@"Application-specific arguments are not supported.\n"] ||
      [stderrText isEqualToString:@"Invalid command-line arguments. Use --content <file> and optionally --genesis-sram for Genesis content.\n"];
  return completed && task.terminationStatus != 0 && genericRejection &&
         !leaksPath && noSideEffects;
}

static int lf_probe_product_arguments(NSString *executable) {
  char scratchTemplate[] = "/tmp/libfuturo-product-args.XXXXXX";
  char *scratchBytes = mkdtemp(scratchTemplate);
  if (scratchBytes == NULL) {
    (void)fprintf(stderr, "product_argument_controls: scratch=failed\n");
    return 1;
  }
  NSString *scratch = [NSString stringWithUTF8String:scratchBytes];
  NSString *contentPath = [scratch stringByAppendingPathComponent:
      @"PRIVATE_ARG_CONTENT_SENTINEL.a78"];
  NSString *faultPath = [scratch stringByAppendingPathComponent:
      @"PRIVATE_ARG_FAULT_SENTINEL.a78"];
  NSString *resultPath = [scratch stringByAppendingPathComponent:
      @"PRIVATE_ARG_RESULT_SENTINEL"];
  NSString *progressTarget = [scratch stringByAppendingPathComponent:
      @"PRIVATE_ARG_PROGRESS_SENTINEL"];
  NSString *shutdownPath = [scratch stringByAppendingPathComponent:
      @"PRIVATE_ARG_SHUTDOWN_SENTINEL"];
  NSArray<NSString *> *privatePaths = @[
    contentPath, faultPath, resultPath, progressTarget,
    [progressTarget stringByAppendingString:@".progress"], shutdownPath,
  ];
  NSArray<NSArray<NSString *> *> *probes = @[
    @[@"--content", contentPath, @"--genesis-sram"],
    @[@"--test-scheduler-retry", faultPath],
    @[@"--test-result-file", resultPath],
    @[@"--test-production-view", @"--content", contentPath,
      @"--test-result-file", progressTarget],
    @[@"--test-drain-quit"],
    @[@"--test-nes-replay", progressTarget],
    @[@"--test-validate-nes-replay-context", progressTarget],
  ];
  BOOL allRejected = YES;
  for (NSArray<NSString *> *probe in probes) {
    if (!lf_run_argument_probe(executable, probe, privatePaths)) {
      allRejected = NO;
      break;
    }
  }
  NSError *cleanupError = nil;
  const BOOL cleaned = [[NSFileManager defaultManager]
      removeItemAtPath:scratch error:&cleanupError];
  if (!allRejected || !cleaned) {
    (void)fprintf(stderr,
                  "product_argument_controls: rejected=%d cleanup=%d result=fail\n",
                  allRejected, cleaned);
    return 1;
  }
  (void)printf("product_argument_controls: rejected=7 cleanup=confirmed result=pass\n");
  return 0;
}

int main(int argc, char **argv) {
  @autoreleasepool {
    if (argc == 3 && strcmp(argv[1], "--probe-arguments") == 0) {
      NSString *executable = [NSString stringWithUTF8String:argv[2]];
      if (executable == nil || executable.length == 0U) {
        return 2;
      }
      return lf_probe_product_arguments(executable);
    }
    BOOL palProfile = NO;
    const char *bundlePathArgument = NULL;
    NSString *contentPath = nil;
    if (argc == 2) {
      bundlePathArgument = argv[1];
    } else if (argc == 4 && strcmp(argv[1], "--content") == 0) {
      contentPath = [NSString stringWithUTF8String:argv[2]];
      if (contentPath.length != 0U && [contentPath isAbsolutePath]) {
        bundlePathArgument = argv[3];
      }
    } else if (argc == 4 && strcmp(argv[1], "--profile") == 0) {
      if (strcmp(argv[2], "api7") == 0) {
        bundlePathArgument = argv[3];
      } else if (strcmp(argv[2], "pal") == 0) {
        palProfile = YES;
        bundlePathArgument = argv[3];
      }
    }
    if (bundlePathArgument == NULL) {
      (void)fprintf(stderr,
                    "usage: product_app_supervisor [--profile api7|pal | --content <absolute-fixture>] <app-bundle> | --probe-arguments <executable>\n");
      return 2;
    }
    NSString *expectedBundleIdentifier = palProfile
        ? @"org.libfuturo.player.pal"
        : @"org.libfuturo.player";
    NSString *expectedBundleName = palProfile ? @"LibFuturo PAL" : @"LibFuturo";
    NSString *expectedBundleDirectory = palProfile
        ? @"LibFuturo PAL.app"
        : @"libfuturo_player.app";
    NSString *expectedExecutable = palProfile
        ? @"LibFuturo PAL"
        : @"libfuturo_player";
    NSString *bundlePath = [NSString stringWithUTF8String:bundlePathArgument];
    NSBundle *bundle = [NSBundle bundleWithURL:
        [NSURL fileURLWithPath:bundlePath isDirectory:YES]];
    NSString *bundleDirectory = bundle.bundleURL.lastPathComponent;
    const BOOL directoryMatches =
        [bundleDirectory isEqualToString:expectedBundleDirectory] ||
        (!palProfile && [bundleDirectory isEqualToString:@"LibFuturo.app"]);
    if (bundle == nil ||
        ![bundle.bundleIdentifier isEqualToString:expectedBundleIdentifier] ||
        ![bundle.infoDictionary[@"CFBundleName"]
            isEqualToString:expectedBundleName] ||
        !directoryMatches ||
        ![bundle.executableURL.lastPathComponent
            isEqualToString:expectedExecutable]) {
      (void)fprintf(stderr,
                    "product_app_supervisor: unexpected bundle identity\n");
      return 2;
    }

    NSWorkspaceOpenConfiguration *configuration =
        [NSWorkspaceOpenConfiguration configuration];
    configuration.activates = NO;
    configuration.createsNewApplicationInstance = YES;
    configuration.hidesOthers = NO;
    if (contentPath != nil) {
      configuration.arguments = @[@"--content", contentPath];
    }
    __block NSRunningApplication *application = nil;
    __block NSError *launchError = nil;
    __block BOOL launchCompleted = NO;
    [[NSWorkspace sharedWorkspace]
        openApplicationAtURL:bundle.bundleURL
               configuration:configuration
           completionHandler:^(NSRunningApplication *launched,
                               NSError *error) {
             application = launched;
             launchError = error;
             launchCompleted = YES;
           }];
    NSDate *launchDeadline = [NSDate dateWithTimeIntervalSinceNow:20.0];
    while (!launchCompleted && [launchDeadline timeIntervalSinceNow] > 0.0) {
      (void)CFRunLoopRunInMode(kCFRunLoopDefaultMode, 0.02, true);
      (void)poll(NULL, 0U, 20);
    }
    if (!launchCompleted || launchError != nil || application == nil ||
        application.processIdentifier <= 0 ||
        ![application.bundleIdentifier
            isEqualToString:expectedBundleIdentifier] ||
        !lf_same_bundle_path(application.bundleURL, bundle.bundleURL)) {
      const char *appID = application.bundleIdentifier.UTF8String;
      const char *appPath = application.bundleURL.path.UTF8String;
      const char *errorDomain = launchError.domain.UTF8String;
      const char *errorDescription = launchError.localizedDescription.UTF8String;
      (void)fprintf(stderr,
                    "product_app_supervisor: identity check failed completed=%d error=%s:%ld description=%s pid=%d id=%s path=%s expected-path=%s terminated=%d\n",
                    launchCompleted,
                    errorDomain == NULL ? "(none)" : errorDomain,
                    (long)launchError.code,
                    errorDescription == NULL ? "(none)" : errorDescription,
                    (int)application.processIdentifier,
                    appID == NULL ? "(none)" : appID,
                    appPath == NULL ? "(none)" : appPath,
                    bundle.bundleURL.path.UTF8String == NULL
                        ? "(none)"
                        : bundle.bundleURL.path.UTF8String,
                    application.isTerminated);
      if (application != nil) {
        (void)lf_stop_exact_application(application,
                                        application.processIdentifier,
                                        expectedBundleIdentifier,
                                        bundle.bundleURL);
      }
      return 1;
    }

    const pid_t launchedPID = application.processIdentifier;
    NSRunningApplication *launchedApplication = application;
    NSDate *processDeadline = [NSDate dateWithTimeIntervalSinceNow:5.0];
    while (launchedApplication.isTerminated &&
           [processDeadline timeIntervalSinceNow] > 0.0) {
      NSRunningApplication *current =
          [NSRunningApplication runningApplicationWithProcessIdentifier:launchedPID];
      if (current != nil) {
        launchedApplication = current;
      }
      if (!launchedApplication.isTerminated) {
        break;
      }
      (void)CFRunLoopRunInMode(kCFRunLoopDefaultMode, 0.02, true);
      (void)poll(NULL, 0U, 20);
    }
    if (launchedApplication.isTerminated ||
        launchedApplication.processIdentifier != launchedPID ||
        ![launchedApplication.bundleIdentifier
            isEqualToString:expectedBundleIdentifier] ||
        !lf_same_bundle_path(launchedApplication.bundleURL,
                             bundle.bundleURL)) {
      (void)fprintf(stderr,
                    "product_app_supervisor: launched process did not remain live pid=%d terminated=%d id=%s path=%s\n",
                    (int)launchedPID, launchedApplication.isTerminated,
                    launchedApplication.bundleIdentifier.UTF8String ?: "(none)",
                    launchedApplication.bundleURL.path.UTF8String ?: "(none)");
      (void)lf_stop_exact_application(launchedApplication, launchedPID,
                                      expectedBundleIdentifier,
                                      bundle.bundleURL);
      return 1;
    }

    NSString *readyTitle = contentPath != nil
        ? [NSString stringWithFormat:@"libfuturo — Ready: %@",
                                     contentPath.lastPathComponent]
        : nil;
    BOOL expectedWindowVisible = NO;
    NSDate *windowDeadline = [NSDate dateWithTimeIntervalSinceNow:10.0];
    BOOL hasWindow = NO;
    while ([windowDeadline timeIntervalSinceNow] > 0.0 &&
           !launchedApplication.isTerminated) {
      hasWindow = lf_process_has_window(launchedApplication.processIdentifier,
                                        readyTitle, &expectedWindowVisible);
      if (hasWindow && expectedWindowVisible) {
        break;
      }
      (void)CFRunLoopRunInMode(kCFRunLoopDefaultMode, 0.02, true);
      (void)poll(NULL, 0U, 20);
    }
    if (!hasWindow || !expectedWindowVisible || launchedApplication.isTerminated) {
      (void)lf_stop_exact_application(launchedApplication, launchedPID,
                                      expectedBundleIdentifier,
                                      bundle.bundleURL);
      (void)fprintf(stderr,
                    "product_app_supervisor: expected %s was not observed\n",
                    contentPath != nil ? "ready content window" : "initial picker");
      return 1;
    }

    const BOOL terminated = lf_stop_exact_application(
        launchedApplication, launchedPID, expectedBundleIdentifier,
        bundle.bundleURL);
    if (!terminated ||
        lf_process_has_window(launchedApplication.processIdentifier, nil, NULL)) {
      (void)fprintf(stderr,
                    "product_app_supervisor: launched process or window survived cleanup\n");
      return 1;
    }
    (void)printf("product_app_supervisor: profile=%s identity=%s %s termination=clean result=pass\n",
                 contentPath != nil ? "core-wave" : (palProfile ? "pal" : "api7"),
                 expectedBundleIdentifier.UTF8String,
                 contentPath != nil ? "content=ready" : "picker=visible");
    return 0;
  }
}
