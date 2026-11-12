/* SPDX-License-Identifier: MIT */

#import <AppKit/AppKit.h>
#import <CoreGraphics/CoreGraphics.h>
#import <Foundation/Foundation.h>

#include <stdio.h>
#include <poll.h>
#include <string.h>

static BOOL lf_process_has_window(pid_t pid, BOOL *openPanelVisible) {
  if (openPanelVisible != NULL) {
    *openPanelVisible = NO;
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
    if (openPanelVisible != NULL &&
        ([name localizedCaseInsensitiveContainsString:@"open"] ||
         [name localizedCaseInsensitiveContainsString:@"choose a file"])) {
      *openPanelVisible = YES;
    }
  }
  CFRelease(windows);
  return foundWindow;
}

static void lf_run_loop_for(double seconds) {
  NSDate *limit = [NSDate dateWithTimeIntervalSinceNow:seconds];
  while ([limit timeIntervalSinceNow] > 0.0) {
    (void)CFRunLoopRunInMode(kCFRunLoopDefaultMode, 0.02, true);
    (void)poll(NULL, 0U, 20);
  }
}

static BOOL lf_stop_exact_application(NSRunningApplication *application) {
  if (application == nil || application.isTerminated) {
    return YES;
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

int main(int argc, char **argv) {
  @autoreleasepool {
    if (argc != 2) {
      (void)fprintf(stderr, "usage: product_app_supervisor <app-bundle>\n");
      return 2;
    }
    NSString *bundlePath = [NSString stringWithUTF8String:argv[1]];
    NSBundle *bundle = [NSBundle bundleWithURL:
        [NSURL fileURLWithPath:bundlePath isDirectory:YES]];
    if (bundle == nil ||
        ![bundle.bundleIdentifier isEqualToString:@"org.libfuturo.player"] ||
        ![bundle.executableURL.lastPathComponent
            isEqualToString:@"libfuturo_player"]) {
      (void)fprintf(stderr,
                    "product_app_supervisor: unexpected bundle identity\n");
      return 2;
    }

    NSWorkspaceOpenConfiguration *configuration =
        [NSWorkspaceOpenConfiguration configuration];
    configuration.activates = NO;
    configuration.createsNewApplicationInstance = YES;
    configuration.hidesOthers = NO;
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
        application.isTerminated || application.processIdentifier <= 0 ||
        ![application.bundleIdentifier
            isEqualToString:@"org.libfuturo.player"] ||
        ![application.bundleURL.path isEqualToString:bundle.bundleURL.path]) {
      const char *appID = application.bundleIdentifier.UTF8String;
      const char *appPath = application.bundleURL.path.UTF8String;
      const char *errorDomain = launchError.domain.UTF8String;
      const char *errorDescription = launchError.localizedDescription.UTF8String;
      (void)fprintf(stderr,
                    "product_app_supervisor: identity check failed completed=%d error=%s:%ld description=%s pid=%d id=%s path=%s\n",
                    launchCompleted,
                    errorDomain == NULL ? "(none)" : errorDomain,
                    (long)launchError.code,
                    errorDescription == NULL ? "(none)" : errorDescription,
                    (int)application.processIdentifier,
                    appID == NULL ? "(none)" : appID,
                    appPath == NULL ? "(none)" : appPath);
      (void)lf_stop_exact_application(application);
      return 1;
    }

    BOOL openPanelVisible = NO;
    NSDate *windowDeadline = [NSDate dateWithTimeIntervalSinceNow:10.0];
    BOOL hasWindow = NO;
    while ([windowDeadline timeIntervalSinceNow] > 0.0 &&
           !application.isTerminated) {
      hasWindow = lf_process_has_window(application.processIdentifier,
                                        &openPanelVisible);
      if (hasWindow && openPanelVisible) {
        break;
      }
      (void)CFRunLoopRunInMode(kCFRunLoopDefaultMode, 0.02, true);
      (void)poll(NULL, 0U, 20);
    }
    if (!hasWindow || !openPanelVisible || application.isTerminated) {
      (void)lf_stop_exact_application(application);
      (void)fprintf(stderr,
                    "product_app_supervisor: app window or initial picker was not observed\n");
      return 1;
    }

    const BOOL terminated = lf_stop_exact_application(application);
    if (!terminated ||
        lf_process_has_window(application.processIdentifier, NULL)) {
      (void)fprintf(stderr,
                    "product_app_supervisor: launched process or window survived cleanup\n");
      return 1;
    }
    (void)printf("product_app_supervisor: identity=org.libfuturo.player picker=visible termination=clean result=pass\n");
    return 0;
  }
}
