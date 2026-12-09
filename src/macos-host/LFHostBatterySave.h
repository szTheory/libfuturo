/* SPDX-License-Identifier: MIT */
#ifndef LIBFUTURO_MACOS_HOST_LFHOSTBATTERYSAVE_H
#define LIBFUTURO_MACOS_HOST_LFHOSTBATTERYSAVE_H

#import "LFHost.h"

NS_ASSUME_NONNULL_BEGIN

FOUNDATION_EXPORT const NSUInteger LFHostBatterySaveDMGExtent;
FOUNDATION_EXPORT NSString *const LFHostBatterySaveMediaIdentity;

typedef NS_ENUM(NSUInteger, LFHostBatterySaveOutcome) {
  LFHostBatterySaveOutcomeRejected = 1,
  LFHostBatterySaveOutcomeWriteFailed = 2,
  LFHostBatterySaveOutcomeConflict = 3,
};

FOUNDATION_EXPORT NSString *const LFHostBatterySaveErrorDomain;
FOUNDATION_EXPORT const NSInteger LFHostBatterySaveErrorConflict;

typedef void (^LFHostBatterySaveOutcomeHandler)(
    LFHostBatterySaveOutcome outcome, NSError *error);

@interface LFHostBatterySaveIdentity : NSObject

@property(nonatomic, copy, readonly) NSString *profileID;
@property(nonatomic, copy, readonly) NSString *configurationID;
@property(nonatomic, copy, readonly) NSString *mediaIdentity;
@property(nonatomic, copy, readonly) NSData *contentDigest;
@property(nonatomic, readonly) NSUInteger contentLength;
@property(nonatomic, readonly) NSUInteger mediaExtent;
@property(nonatomic, copy, readonly) NSString *fileKey;

- (nullable instancetype)initWithProfileID:(NSString *)profileID
                             configurationID:(NSString *)configurationID
                               contentBytes:(NSData *)contentBytes
                               mediaIdentity:(NSString *)mediaIdentity
                                  mediaExtent:(NSUInteger)mediaExtent
                                       error:(NSError **)error
    NS_DESIGNATED_INITIALIZER;

- (instancetype)init NS_UNAVAILABLE;

@end

@interface LFHostBatterySaveStore : NSObject

@property(nonatomic, copy, readonly) NSURL *rootURL;

- (nullable instancetype)initWithRootURL:(NSURL *)rootURL
                                   error:(NSError **)error
    NS_DESIGNATED_INITIALIZER;

- (instancetype)init NS_UNAVAILABLE;

+ (nullable instancetype)applicationStoreWithError:(NSError **)error;

/* Nil with no error means there is no save yet. A malformed or mismatched
   record returns an error and is never modified. */
- (nullable NSData *)readPayloadForIdentity:(LFHostBatterySaveIdentity *)identity
                                      error:(NSError **)error;

- (nullable NSData *)readPayloadForIdentity:(LFHostBatterySaveIdentity *)identity
                               recordVersion:(NSData * _Nullable * _Nullable)recordVersion
                                      error:(NSError **)error;

/* The complete record is staged in this directory, validated, and atomically
   renamed over the existing record only if recordVersion still matches the
   record observed when this session opened. Writes are serialized across
   player processes. A success result is not a power-loss durability guarantee. */
- (BOOL)writePayload:(NSData *)payload
        forIdentity:(LFHostBatterySaveIdentity *)identity
               error:(NSError **)error;

- (BOOL)writePayload:(NSData *)payload
        forIdentity:(LFHostBatterySaveIdentity *)identity
 expectedRecordVersion:(NSData * _Nullable)recordVersion
               error:(NSError **)error;

@end

/* Private host-session feedback API. The app may register this once before
   opening content; absent handlers are a no-op for headless sessions. */
@class LFHostSession;
@interface LFHostSession (BatterySaveOutcome)
- (void)setBatterySaveOutcomeHandler:(nullable LFHostBatterySaveOutcomeHandler)handler;
@end

NS_ASSUME_NONNULL_END

#endif
