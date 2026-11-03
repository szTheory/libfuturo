/* SPDX-License-Identifier: MIT */

#define _POSIX_C_SOURCE 200809L
#define _DARWIN_C_SOURCE 1

#import <AppKit/AppKit.h>
#import <CoreFoundation/CoreFoundation.h>
#import <Foundation/Foundation.h>

#include <errno.h>
#include <fcntl.h>
#include <limits.h>
#include <poll.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <sys/stat.h>
#include <time.h>
#include <unistd.h>

typedef enum {
  LFRequestTerminate,
  LFRequestForceTerminate,
} LFTerminationRequest;

static uint64_t lf_monotonic_milliseconds(void) {
  struct timespec now;
  if (clock_gettime(CLOCK_MONOTONIC, &now) != 0) {
    return 0U;
  }
  return (uint64_t)now.tv_sec * UINT64_C(1000) +
         (uint64_t)now.tv_nsec / UINT64_C(1000000);
}

static int lf_write_status(NSString *statusPath, const char *state,
                           uint64_t sequence, int errorCode) {
  char temporaryPath[PATH_MAX];
  const char *path = statusPath.fileSystemRepresentation;
  int pathLength = snprintf(temporaryPath, sizeof(temporaryPath), "%s.tmp.%ld",
                            path, (long)getpid());
  if (pathLength < 0 || (size_t)pathLength >= sizeof(temporaryPath)) {
    errno = ENAMETOOLONG;
    return -1;
  }

  int descriptor = open(temporaryPath, O_WRONLY | O_CREAT | O_TRUNC | O_CLOEXEC,
                        S_IRUSR | S_IWUSR);
  if (descriptor < 0) {
    return -1;
  }

  char line[160];
  int lineLength;
  if (strcmp(state, "unknown") == 0) {
    lineLength = snprintf(line, sizeof(line), "%s %llu %d\n", state,
                          (unsigned long long)sequence, errorCode);
  } else {
    lineLength = snprintf(line, sizeof(line), "%s %llu\n", state,
                          (unsigned long long)sequence);
  }
  if (lineLength < 0 || (size_t)lineLength >= sizeof(line)) {
    (void)close(descriptor);
    (void)unlink(temporaryPath);
    errno = EOVERFLOW;
    return -1;
  }

  size_t bytesWritten = 0U;
  while (bytesWritten < (size_t)lineLength) {
    ssize_t count = write(descriptor, line + bytesWritten,
                          (size_t)lineLength - bytesWritten);
    if (count < 0 && errno == EINTR) {
      continue;
    }
    if (count <= 0) {
      int savedError = errno;
      (void)close(descriptor);
      (void)unlink(temporaryPath);
      errno = savedError;
      return -1;
    }
    bytesWritten += (size_t)count;
  }

  int closeStatus = close(descriptor);
  if (closeStatus != 0 || rename(temporaryPath, path) != 0) {
    int savedError = errno;
    (void)unlink(temporaryPath);
    errno = savedError;
    return -1;
  }
  return 0;
}

static bool lf_parse_request(const char *line, LFTerminationRequest *request,
                             uint64_t *sequence) {
  const char *digits;
  if (strncmp(line, "TERMINATE ", 10U) == 0) {
    *request = LFRequestTerminate;
    digits = line + 10U;
  } else if (strncmp(line, "FORCE_TERMINATE ", 16U) == 0) {
    *request = LFRequestForceTerminate;
    digits = line + 16U;
  } else {
    return false;
  }

  if (*digits == '\0') {
    return false;
  }
  uint64_t parsed = 0U;
  for (const unsigned char *character = (const unsigned char *)digits;
       *character != (unsigned char)'\0'; ++character) {
    if (*character < (unsigned char)'0' ||
        *character > (unsigned char)'9') {
      return false;
    }
    uint64_t digit = (uint64_t)(*character - (unsigned char)'0');
    if (parsed > (UINT64_MAX - digit) / UINT64_C(10)) {
      return false;
    }
    parsed = parsed * UINT64_C(10) + digit;
  }
  if (parsed == 0U) {
    return false;
  }
  *sequence = parsed;
  return true;
}

@interface LFNativeSmokeSupervisor : NSObject {
@private
  char _controlLine[512];
  size_t _controlLineLength;
  BOOL _discardingControlLine;
}
@property(nonatomic, copy) NSString *statusPath;
@property(nonatomic, strong) NSRunningApplication *application;
@property(nonatomic, strong) NSError *launchError;
@property(nonatomic) BOOL launchCompleted;
@property(nonatomic) BOOL terminationRequested;
@property(nonatomic) BOOL normalTerminationSent;
@property(nonatomic) BOOL forceTerminationRequested;
@property(nonatomic) BOOL failed;
@property(nonatomic) uint64_t lastSequence;
@property(nonatomic) uint64_t forceDeadlineMilliseconds;
- (int)runWithBundlePath:(NSString *)bundlePath
               arguments:(NSArray<NSString *> *)arguments;
@end

@implementation LFNativeSmokeSupervisor

- (BOOL)publishState:(const char *)state errorCode:(int)errorCode {
  if (lf_write_status(self.statusPath, state, self.lastSequence, errorCode) ==
      0) {
    return YES;
  }
  (void)fprintf(stderr, "native smoke supervisor: cannot write status: %s\n",
                strerror(errno));
  self.failed = YES;
  return NO;
}

- (void)publishUnknown:(int)errorCode message:(const char *)message {
  (void)fprintf(stderr, "native smoke supervisor: %s\n", message);
  (void)[self publishState:"unknown" errorCode:errorCode];
  self.failed = YES;
}

- (BOOL)requestNormalTermination {
  if (self.application == nil) {
    return YES;
  }
  if (self.application.isTerminated) {
    return [self publishState:"terminated" errorCode:0];
  }
  if (![self.application terminate] && !self.application.isTerminated) {
    [self publishUnknown:EIO message:"normal termination request was rejected"];
    return NO;
  }
  self.normalTerminationSent = YES;
  self.forceDeadlineMilliseconds =
      lf_monotonic_milliseconds() + UINT64_C(5000);
  return [self publishState:"running" errorCode:0];
}

- (BOOL)requestForceTermination {
  if (self.application == nil) {
    [self publishUnknown:ESRCH
                 message:"cannot force terminate before LaunchServices returns the app instance"];
    return NO;
  }
  if (self.application.isTerminated) {
    return [self publishState:"terminated" errorCode:0];
  }
  if (!self.normalTerminationSent) {
    self.terminationRequested = YES;
    if (![self requestNormalTermination]) {
      return NO;
    }
  }
  self.forceTerminationRequested = YES;
  const uint64_t now = lf_monotonic_milliseconds();
  if (now >= self.forceDeadlineMilliseconds) {
    if (![self.application forceTerminate] &&
        !self.application.isTerminated) {
      [self publishUnknown:EIO message:"force termination request was rejected"];
      return NO;
    }
    self.forceTerminationRequested = NO;
  }
  return [self publishState:"running" errorCode:0];
}

- (BOOL)handleRequestLine:(const char *)line {
  LFTerminationRequest request;
  uint64_t sequence = 0U;
  if (!lf_parse_request(line, &request, &sequence)) {
    (void)fprintf(stderr,
                  "native smoke supervisor: malformed control request ignored\n");
    return YES;
  }
  if (sequence <= self.lastSequence) {
    (void)fprintf(stderr,
                  "native smoke supervisor: stale control request ignored\n");
    return YES;
  }

  self.lastSequence = sequence;
  if (self.application == nil) {
    if (request == LFRequestForceTerminate) {
      [self publishUnknown:ESRCH
                   message:"force termination requested without a known app instance"];
      return NO;
    }
    self.terminationRequested = YES;
    return [self publishState:"starting" errorCode:0];
  }
  if (self.application.isTerminated) {
    return [self publishState:"terminated" errorCode:0];
  }

  if (request == LFRequestTerminate) {
    self.terminationRequested = YES;
    return [self requestNormalTermination];
  }
  self.terminationRequested = YES;
  return [self requestForceTermination];
}

- (BOOL)readControlRequests {
  struct pollfd controlDescriptor = {STDIN_FILENO, POLLIN, 0};
  int pollStatus = poll(&controlDescriptor, 1U, 0);
  if (pollStatus < 0) {
    if (errno == EINTR) {
      return YES;
    }
    [self publishUnknown:errno message:"control channel poll failed"];
    return NO;
  }
  if (pollStatus == 0) {
    return YES;
  }
  if ((controlDescriptor.revents & (POLLERR | POLLHUP | POLLNVAL)) != 0) {
    [self publishUnknown:EPIPE message:"control channel closed unexpectedly"];
    return NO;
  }

  char bytes[256];
  ssize_t count = read(STDIN_FILENO, bytes, sizeof(bytes));
  if (count < 0) {
    if (errno == EINTR || errno == EAGAIN) {
      return YES;
    }
    [self publishUnknown:errno message:"control channel read failed"];
    return NO;
  }
  if (count == 0) {
    [self publishUnknown:EPIPE message:"control channel reached EOF"];
    return NO;
  }

  for (ssize_t index = 0; index < count; ++index) {
    char character = bytes[index];
    if (character == '\n') {
      if (!_discardingControlLine) {
        _controlLine[_controlLineLength] = '\0';
        if (![self handleRequestLine:_controlLine]) {
          return NO;
        }
      }
      _controlLineLength = 0U;
      _discardingControlLine = NO;
    } else if (_discardingControlLine) {
      continue;
    } else if (character == '\0' ||
               _controlLineLength + 1U >= sizeof(_controlLine)) {
      _controlLineLength = 0U;
      _discardingControlLine = YES;
      (void)fprintf(stderr,
                    "native smoke supervisor: malformed or oversized control request ignored\n");
    } else {
      _controlLine[_controlLineLength] = character;
      ++_controlLineLength;
    }
  }
  return YES;
}

- (BOOL)launchBundleAtPath:(NSString *)bundlePath
                 arguments:(NSArray<NSString *> *)arguments {
  NSURL *bundleURL = [NSURL fileURLWithPath:bundlePath isDirectory:YES];
  NSWorkspaceOpenConfiguration *configuration =
      [NSWorkspaceOpenConfiguration configuration];
  configuration.createsNewApplicationInstance = YES;
  configuration.arguments = arguments;
  self.launchCompleted = NO;
  self.launchError = nil;
  self.application = nil;

  [[NSWorkspace sharedWorkspace]
      openApplicationAtURL:bundleURL
             configuration:configuration
         completionHandler:^(NSRunningApplication *application,
                             NSError *error) {
           dispatch_async(dispatch_get_main_queue(), ^{
             self.application = application;
             self.launchError = error;
             self.launchCompleted = YES;
           });
         }];

  const uint64_t launchDeadline =
      lf_monotonic_milliseconds() + UINT64_C(30000);
  while (!self.launchCompleted &&
         lf_monotonic_milliseconds() < launchDeadline) {
    (void)CFRunLoopRunInMode(kCFRunLoopDefaultMode, 0.02, true);
    if (![self readControlRequests]) {
      return NO;
    }
    if (!self.failed) {
      (void)poll(NULL, 0U, 30);
    }
  }

  if (!self.launchCompleted) {
    [self publishUnknown:ETIMEDOUT
                 message:"LaunchServices did not return an app instance within 30 seconds"];
    return NO;
  }
  if (self.launchError != nil || self.application == nil) {
    const char *detail = self.launchError.localizedDescription.UTF8String;
    if (detail != NULL) {
      (void)fprintf(stderr, "native smoke supervisor: LaunchServices: %s\n",
                    detail);
    }
    [self publishUnknown:ENOENT message:"LaunchServices could not open the app bundle"];
    return NO;
  }
  if (self.application.isTerminated) {
    return [self publishState:"terminated" errorCode:0];
  }

  if (self.terminationRequested) {
    return [self requestNormalTermination];
  }
  return [self publishState:"running" errorCode:0];
}

- (int)runWithBundlePath:(NSString *)bundlePath
               arguments:(NSArray<NSString *> *)arguments {
  if (![self publishState:"starting" errorCode:0]) {
    return 2;
  }
  if (![self launchBundleAtPath:bundlePath arguments:arguments]) {
    return 2;
  }

  for (;;) {
    if (self.application != nil && self.application.isTerminated) {
      if (![self publishState:"terminated" errorCode:0]) {
        return 2;
      }
      return 0;
    }
    if (self.forceTerminationRequested &&
        lf_monotonic_milliseconds() >= self.forceDeadlineMilliseconds) {
      if (![self.application forceTerminate] &&
          !self.application.isTerminated) {
        [self publishUnknown:EIO message:"force termination request was rejected"];
        return 2;
      }
      self.forceTerminationRequested = NO;
    }

    (void)CFRunLoopRunInMode(kCFRunLoopDefaultMode, 0.02, true);
    if (![self readControlRequests]) {
      return 2;
    }
    if (self.failed) {
      return 2;
    }
    (void)poll(NULL, 0U, 30);
  }
}
@end

int main(int argc, char **argv) {
  @autoreleasepool {
    if (argc < 4 || strcmp(argv[3], "--") != 0) {
      (void)fprintf(stderr,
                    "usage: %s <status-path> <app-bundle> -- <app-argument>...\n",
                    argv[0]);
      return 2;
    }
    NSString *statusPath = [NSString stringWithUTF8String:argv[1]];
    NSString *bundlePath = [NSString stringWithUTF8String:argv[2]];
    if (statusPath == nil || bundlePath == nil) {
      (void)fprintf(stderr, "native smoke supervisor: invalid UTF-8 path\n");
      return 2;
    }
    NSMutableArray<NSString *> *arguments = [NSMutableArray array];
    for (int index = 4; index < argc; ++index) {
      NSString *argument = [NSString stringWithUTF8String:argv[index]];
      if (argument == nil) {
        (void)fprintf(stderr,
                      "native smoke supervisor: invalid UTF-8 app argument\n");
        return 2;
      }
      [arguments addObject:argument];
    }

    LFNativeSmokeSupervisor *supervisor =
        [[LFNativeSmokeSupervisor alloc] init];
    supervisor.statusPath = statusPath;
    return [supervisor runWithBundlePath:bundlePath arguments:arguments];
  }
}
