/* SPDX-License-Identifier: MIT */
#import "LFDisplayAdapter.h"
#import "LFHost.h"
#import "LFHostSessionTesting.h"

#import <QuartzCore/QuartzCore.h>

#include "muhtari_oracle.h"
#if defined(LF_HOST_DUAL_PROFILE)
#include "gabbaboy_oracle.h"
#endif
#if defined(LF_HOST_PROFILE_PAL)
#include "muhtari_pal_oracle.h"
#endif

#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

@interface LFHostSession (DisplayTests)
- (BOOL)enableManualTimerDeliveryForTesting;
- (void)deliverTimerForTestingWithCompletion:(dispatch_block_t)completion;
- (void)barrierOwnerForTesting:(dispatch_block_t)completion;
@end

typedef struct {
  uint8_t index;
  uint8_t red;
  uint8_t green;
  uint8_t blue;
} LiteralColor;

static const LiteralColor kLiteralColors[] = {
    {0x00U, 0U, 0U, 0U},
    {0x11U, 58U, 43U, 0U},
    {0x22U, 102U, 40U, 0U},
    {0x33U, 132U, 39U, 0U},
    {0x44U, 148U, 45U, 65U},
    {0x51U, 91U, 0U, 71U},
    {0x52U, 107U, 0U, 89U},
    {0x53U, 122U, 17U, 105U},
    {0x54U, 137U, 40U, 120U},
    {0x61U, 66U, 0U, 119U},
    {0x62U, 83U, 0U, 134U},
    {0x63U, 100U, 25U, 148U},
    {0x64U, 115U, 47U, 162U},
};

static int fail(const char *message) {
  (void)fprintf(stderr, "host_display: %s failed\n", message);
  return EXIT_FAILURE;
}

#if defined(LF_HOST_EXPERIMENTAL_NES)
static BOOL close_enough(CGFloat left, CGFloat right);

static int check_nes_rgb_surface(void) {
  static const uint8_t sourcePixels[22] = {
      0x12U, 0x34U, 0x56U, 0xA1U, 0xB2U, 0xC3U, 0xDEU, 0xADU, 0xBEU,
      0xEFU, 0x99U, 0x88U, 0x77U, 0x66U, 0x01U, 0x23U, 0x45U, 0xFEU,
      0xDCU, 0xBAU, 0x98U, 0x76U};
  static const uint8_t expectedRGBA[24] = {
      0x12U, 0x34U, 0x56U, 0xFFU, 0xA1U, 0xB2U, 0xC3U, 0xFFU,
      0xDEU, 0xADU, 0xBEU, 0xFFU, 0x66U, 0x01U, 0x23U, 0xFFU,
      0x45U, 0xFEU, 0xDCU, 0xFFU, 0xBAU, 0x98U, 0x76U, 0xFFU};
  NSData *source = [NSData dataWithBytes:sourcePixels length:sizeof(sourcePixels)];
  LFDisplaySurface *surface = [LFDisplayAdapter surfaceForRGB24:source
      width:3U height:2U rowBytes:13U generation:91U];
  if (surface == nil || surface.width != 3U || surface.height != 2U ||
      surface.bytesPerRow != 12U || surface.generation != 91U ||
      surface.rgbaBytes.length != sizeof(expectedRGBA) ||
      memcmp(surface.rgbaBytes.bytes, expectedRGBA, sizeof(expectedRGBA)) != 0) {
    return fail("NES padded RGB24 literal conversion and opaque alpha");
  }
  NSData *truncated = [NSData dataWithBytes:sourcePixels length:21U];
  NSData *tiny = [NSData dataWithBytes:sourcePixels length:1U];
  if ([LFDisplayAdapter surfaceForRGB24:truncated width:3U height:2U
      rowBytes:13U generation:1U] != nil ||
      [LFDisplayAdapter surfaceForRGB24:source width:3U height:2U
      rowBytes:8U generation:1U] != nil ||
      [LFDisplayAdapter surfaceForRGB24:tiny width:NSUIntegerMax height:2U
      rowBytes:NSUIntegerMax generation:1U] != nil) {
    return fail("NES RGB24 truncated, wrong-stride, and overflow refusal");
  }
  const CGRect fitted = [LFDisplayAdapter destinationRectForBounds:
      CGRectMake(0.0, 0.0, 512.0, 480.0) backingScale:1.0
      width:256U height:240U];
  if (!close_enough(fitted.origin.x, 0.0) ||
      !close_enough(fitted.origin.y, 0.0) ||
      !close_enough(fitted.size.width, 512.0) ||
      !close_enough(fitted.size.height, 480.0)) {
    return fail("NES RGB24 fitted raster geometry");
  }
  return EXIT_SUCCESS;
}
#endif

static BOOL wait_semaphore(dispatch_semaphore_t semaphore,
                           NSTimeInterval timeout) {
  const int64_t nanoseconds = (int64_t)(timeout * 1000000000.0);
  return dispatch_semaphore_wait(
             semaphore,
             dispatch_time(DISPATCH_TIME_NOW, nanoseconds)) == 0;
}

static BOOL pixel_equals(const uint8_t *bytes, size_t bytesPerRow,
                         size_t x, size_t y, uint8_t red, uint8_t green,
                         uint8_t blue, uint8_t alpha) {
  const uint8_t *pixel = bytes + y * bytesPerRow + x * 4U;
  return pixel[0] == red && pixel[1] == green && pixel[2] == blue &&
         pixel[3] == alpha;
}

static BOOL close_enough(CGFloat left, CGFloat right) {
  return fabs((double)(left - right)) < 0.0001;
}

static NSMutableData *make_test_indices(NSUInteger stride,
                                        NSUInteger *literalX) {
  NSMutableData *raw = [NSMutableData
      dataWithLength:stride * (NSUInteger)LFDisplayHeight];
  uint8_t *bytes = raw.mutableBytes;
  memset(bytes, 0xCC, raw.length);
  for (NSUInteger y = 0U; y < (NSUInteger)LFDisplayHeight; ++y) {
    memset(bytes + y * stride, 0U, (NSUInteger)LFDisplayWidth);
  }
  bytes[0U] = UINT8_C(0x11);
  bytes[(NSUInteger)LFDisplayWidth - 1U] = UINT8_C(0x22);
  bytes[(NSUInteger)(LFDisplayHeight - 1U) * stride] = UINT8_C(0x33);
  bytes[(NSUInteger)(LFDisplayHeight - 1U) * stride +
        (NSUInteger)LFDisplayWidth - 1U] = UINT8_C(0x44);
  for (NSUInteger index = 0U;
       index < sizeof(kLiteralColors) / sizeof(kLiteralColors[0]); ++index) {
    const NSUInteger x = 8U + index * 9U;
    literalX[index] = x;
    bytes[10U * stride + x] = kLiteralColors[index].index;
  }
  return raw;
}

static CALayer *make_display_layer(LFDisplaySurface *surface,
                                   CGSize pointSize, CGFloat backingScale,
                                   CGRect *destinationOut) {
  CALayer *root = [CALayer layer];
  root.bounds = CGRectMake(0.0, 0.0, pointSize.width, pointSize.height);
  root.frame = root.bounds;
  root.contentsScale = backingScale;
  root.backgroundColor = CGColorGetConstantColor(kCGColorBlack);
  root.masksToBounds = YES;
  CALayer *video = [CALayer layer];
  video.contentsScale = backingScale;
  video.contentsGravity = kCAGravityResize;
  video.magnificationFilter = kCAFilterNearest;
  video.minificationFilter = kCAFilterNearest;
  video.frame = [LFDisplayAdapter destinationRectForBounds:root.bounds
                                              backingScale:backingScale
                                                     width:surface.width
                                                    height:surface.height];
  CGImageRef image = [LFDisplayAdapter copyCGImageForSurface:surface];
  if (image == NULL) {
    return nil;
  }
  video.contents = (__bridge id)image;
  CGImageRelease(image);
  [root addSublayer:video];
  [CATransaction flush];
  if (destinationOut != NULL) {
    *destinationOut = video.frame;
  }
  return root;
}

static NSData *capture_layer(CALayer *layer, CGSize pointSize,
                             CGFloat backingScale, size_t *pixelWidthOut,
                             size_t *pixelHeightOut) {
  const size_t pixelWidth =
      (size_t)floor((double)(pointSize.width * backingScale) + 0.5);
  const size_t pixelHeight =
      (size_t)floor((double)(pointSize.height * backingScale) + 0.5);
  const size_t bytesPerRow = pixelWidth * 4U;
  NSMutableData *pixels =
      [NSMutableData dataWithLength:bytesPerRow * pixelHeight];
  CGColorSpaceRef colorSpace = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
  if (colorSpace == NULL) {
    return nil;
  }
  const CGBitmapInfo bitmapInfo =
      (CGBitmapInfo)kCGBitmapByteOrder32Big |
      (CGBitmapInfo)kCGImageAlphaPremultipliedLast;
  CGContextRef context = CGBitmapContextCreate(
      pixels.mutableBytes, pixelWidth, pixelHeight, 8U, bytesPerRow,
      colorSpace, bitmapInfo);
  CGColorSpaceRelease(colorSpace);
  if (context == NULL) {
    return nil;
  }
  CGContextSetShouldAntialias(context, false);
  CGContextSetInterpolationQuality(context, kCGInterpolationNone);
  CGContextSetBlendMode(context, kCGBlendModeCopy);
  CGContextTranslateCTM(context, 0.0, (CGFloat)pixelHeight);
  CGContextScaleCTM(context, backingScale, -backingScale);
  [layer renderInContext:context];
  CGContextRelease(context);
  NSMutableData *topDown =
      [NSMutableData dataWithLength:bytesPerRow * pixelHeight];
  const uint8_t *bottomUpBytes = pixels.bytes;
  uint8_t *topDownBytes = topDown.mutableBytes;
  for (size_t row = 0U; row < pixelHeight; ++row) {
    memcpy(topDownBytes + row * bytesPerRow,
           bottomUpBytes + (pixelHeight - 1U - row) * bytesPerRow,
           bytesPerRow);
  }
  if (pixelWidthOut != NULL) {
    *pixelWidthOut = pixelWidth;
  }
  if (pixelHeightOut != NULL) {
    *pixelHeightOut = pixelHeight;
  }
  return [topDown copy];
}

static int check_geometry(void) {
  struct GeometryCase {
    CGSize view;
    CGFloat scale;
    CGFloat x;
    CGFloat y;
    CGFloat width;
    CGFloat height;
  };
  static const struct GeometryCase cases[] = {
      {{320.0, 242.0}, 1.0, 0.0, 0.0, 320.0, 242.0},
      {{640.0, 500.0}, 1.0, 0.0, 8.0, 640.0, 484.0},
      {{641.0, 500.0}, 1.0, 0.0, 8.0, 640.0, 484.0},
      {{400.0, 242.0}, 1.0, 40.0, 0.0, 320.0, 242.0},
      {{320.0, 300.0}, 1.0, 0.0, 29.0, 320.0, 242.0},
      {{320.0, 242.0}, 2.0, 0.0, 0.0, 320.0, 242.0},
      {{321.0, 251.0}, 2.0, 0.5, 4.5, 320.0, 242.0},
  };
  for (size_t index = 0U; index < sizeof(cases) / sizeof(cases[0]); ++index) {
    const struct GeometryCase *test = &cases[index];
    const CGRect bounds = CGRectMake(0.0, 0.0, test->view.width,
                                     test->view.height);
    const CGRect actual = [LFDisplayAdapter
        destinationRectForBounds:bounds
                    backingScale:test->scale];
    if (!close_enough(actual.origin.x, test->x) ||
        !close_enough(actual.origin.y, test->y) ||
        !close_enough(actual.size.width, test->width) ||
        !close_enough(actual.size.height, test->height)) {
      (void)fprintf(stderr,
                    "host_display: geometry case=%lu actual=%.4fx%.4f+%.4f+%.4f\n",
                    (unsigned long)index, actual.size.width,
                    actual.size.height, actual.origin.x, actual.origin.y);
      return EXIT_FAILURE;
    }
  }
  const CGRect downscaled = [LFDisplayAdapter
      destinationRectForBounds:CGRectMake(0.0, 0.0, 200.0, 151.0)
                  backingScale:1.0];
  const CGFloat inputRatio = 320.0 / 242.0;
  const CGFloat outputRatio = downscaled.size.width / downscaled.size.height;
  if (downscaled.size.width > 200.0 || downscaled.size.height > 151.0 ||
      fabs((double)(outputRatio - inputRatio)) > 0.01) {
    return fail("undersized view preserves aspect ratio");
  }
  return EXIT_SUCCESS;
}

static int check_literal_surface_and_layer(void) {
  const NSUInteger sourceStride = (NSUInteger)LFDisplayWidth + 4U;
  NSUInteger literalX[sizeof(kLiteralColors) / sizeof(kLiteralColors[0])] = {0};
  NSMutableData *raw = make_test_indices(sourceStride, literalX);
  NSData *rawBefore = [raw copy];
  LFDisplaySurface *surface = [LFDisplayAdapter
      surfaceForRawIndices:raw
                  rowBytes:sourceStride
                generation:77U];
  if (surface == nil || surface.generation != 77U ||
      surface.width != (NSUInteger)LFDisplayWidth ||
      surface.height != (NSUInteger)LFDisplayHeight ||
      surface.bytesPerRow != (NSUInteger)LFDisplayWidth * 4U ||
      surface.rgbaBytes.length != (NSUInteger)LFDisplayWidth *
                                      (NSUInteger)LFDisplayHeight * 4U ||
      ![raw isEqualToData:rawBefore]) {
    return fail("surface extent and raw ownership");
  }

  const uint8_t *rgba = surface.rgbaBytes.bytes;
  const size_t rgbaStride = (size_t)surface.bytesPerRow;
  for (size_t index = 0U;
       index < sizeof(kLiteralColors) / sizeof(kLiteralColors[0]); ++index) {
    const LiteralColor *color = &kLiteralColors[index];
    if (!pixel_equals(rgba, rgbaStride, literalX[index], 10U, color->red,
                      color->green, color->blue, UINT8_MAX)) {
      (void)fprintf(stderr,
                    "host_display: palette index=%02x rgba=%u,%u,%u,%u expected=%u,%u,%u,255\n",
                    color->index,
                    rgba[10U * rgbaStride + literalX[index] * 4U],
                    rgba[10U * rgbaStride + literalX[index] * 4U + 1U],
                    rgba[10U * rgbaStride + literalX[index] * 4U + 2U],
                    rgba[10U * rgbaStride + literalX[index] * 4U + 3U],
                    color->red, color->green, color->blue);
      return EXIT_FAILURE;
    }
  }
  if (!pixel_equals(rgba, rgbaStride, 0U, 0U, 58U, 43U, 0U, UINT8_MAX) ||
      !pixel_equals(rgba, rgbaStride, 319U, 0U, 102U, 40U, 0U, UINT8_MAX) ||
      !pixel_equals(rgba, rgbaStride, 0U, 241U, 132U, 39U, 0U, UINT8_MAX) ||
      !pixel_equals(rgba, rgbaStride, 319U, 241U, 148U, 45U, 65U,
                    UINT8_MAX)) {
    return fail("top-down row orientation and edge colors");
  }

  for (NSUInteger scale = 1U; scale <= 2U; ++scale) {
    const CGSize viewSize = CGSizeMake(320.0, 242.0);
    CGRect videoRect = CGRectZero;
    CALayer *layer = make_display_layer(surface, viewSize, (CGFloat)scale,
                                        &videoRect);
    size_t pixelWidth = 0U;
    size_t pixelHeight = 0U;
    NSData *capture = capture_layer(layer, viewSize, (CGFloat)scale,
                                   &pixelWidth, &pixelHeight);
    if (capture == nil || layer == nil || pixelWidth != 320U * scale ||
        pixelHeight != 242U * scale || !CGRectEqualToRect(
            videoRect, CGRectMake(0.0, 0.0, 320.0, 242.0))) {
      return fail("actual layer capture setup at backing scale");
    }
    const uint8_t *captured = capture.bytes;
    const size_t captureStride = pixelWidth * 4U;
    const size_t sampleFactor = scale;
    for (size_t index = 0U;
         index < sizeof(kLiteralColors) / sizeof(kLiteralColors[0]); ++index) {
      const LiteralColor *color = &kLiteralColors[index];
      const size_t x = literalX[index] * sampleFactor;
      const size_t y = 10U * sampleFactor;
      if (!pixel_equals(captured, captureStride, x, y, color->red,
                        color->green, color->blue, UINT8_MAX)) {
        (void)fprintf(stderr,
                      "host_display: actual layer mismatch scale=%lu index=%02x pixel=%lu,%lu actual=%u,%u,%u,%u\n",
                      (unsigned long)scale, color->index,
                      (unsigned long)x, (unsigned long)y,
                      captured[y * captureStride + x * 4U],
                      captured[y * captureStride + x * 4U + 1U],
                      captured[y * captureStride + x * 4U + 2U],
                      captured[y * captureStride + x * 4U + 3U]);
        return EXIT_FAILURE;
      }
    }
  }
  return EXIT_SUCCESS;
}

static int check_dmg_literal_palette_and_geometry(void) {
  static const uint8_t expected[4][4] = {
      {0xE0U, 0xF8U, 0xD0U, UINT8_MAX},
      {0x88U, 0xC0U, 0x70U, UINT8_MAX},
      {0x34U, 0x68U, 0x56U, UINT8_MAX},
      {0x08U, 0x18U, 0x20U, UINT8_MAX},
  };
  const NSUInteger width = 160U;
  const NSUInteger height = 144U;
  const NSUInteger rowBytes = width + 4U;
  NSMutableData *raw = [NSMutableData dataWithLength:rowBytes * height];
  uint8_t *indices = raw.mutableBytes;
  memset(indices, 0xCC, raw.length);
  for (NSUInteger y = 0U; y < height; ++y) {
    for (NSUInteger x = 0U; x < width; ++x) {
      indices[y * rowBytes + x] = (uint8_t)((x + y) & 0x03U);
    }
  }
  NSData *rawBefore = [raw copy];
  LFDisplaySurface *surface = [LFDisplayAdapter
      surfaceForRawIndices:raw
                     width:width
                    height:height
                  rowBytes:rowBytes
                  palette:LFDisplayPaletteDMG
                generation:93U];
  if (surface == nil || surface.width != width || surface.height != height ||
      surface.generation != 93U || surface.bytesPerRow != width * 4U ||
      surface.rgbaBytes.length != width * height * 4U ||
      ![raw isEqualToData:rawBefore]) {
    return fail("DMG surface extent and raw ownership");
  }
  const uint8_t *rgba = surface.rgbaBytes.bytes;
  for (NSUInteger y = 0U; y < height; ++y) {
    for (NSUInteger x = 0U; x < width; ++x) {
      const uint8_t shade = indices[y * rowBytes + x];
      if (!pixel_equals(rgba, (size_t)surface.bytesPerRow, x, y,
                        expected[shade][0], expected[shade][1],
                        expected[shade][2], expected[shade][3])) {
        return fail("independent four-shade DMG literal palette");
      }
    }
  }
  NSMutableData *badIndex = [raw mutableCopy];
  ((uint8_t *)badIndex.mutableBytes)[23U * rowBytes + 71U] = 4U;
  if ([LFDisplayAdapter surfaceForRawIndices:badIndex
                                        width:width
                                       height:height
                                     rowBytes:rowBytes
                                     palette:LFDisplayPaletteDMG
                                   generation:94U] != nil ||
      [LFDisplayAdapter surfaceForRawIndices:raw
                                        width:width - 1U
                                       height:height
                                     rowBytes:rowBytes
                                     palette:LFDisplayPaletteDMG
                                   generation:94U] != nil) {
    return fail("invalid DMG index and geometry are rejected");
  }

  struct GeometryCase {
    CGSize bounds;
    CGFloat backingScale;
    CGRect expectedRect;
  };
  static const struct GeometryCase cases[] = {
      {{600.0, 500.0}, 1.0, {{60.0, 34.0}, {480.0, 432.0}}},
      {{300.0, 600.0}, 1.0, {{70.0, 228.0}, {160.0, 144.0}}},
      {{600.0, 500.0}, 2.0, {{60.0, 34.0}, {480.0, 432.0}}},
      {{300.0, 600.0}, 2.0, {{30.0, 192.0}, {240.0, 216.0}}},
  };
  for (size_t index = 0U; index < sizeof(cases) / sizeof(cases[0]); ++index) {
    const struct GeometryCase *test = &cases[index];
    CGRect actual = CGRectZero;
    CALayer *layer = make_display_layer(surface, test->bounds,
                                        test->backingScale, &actual);
    CALayer *videoLayer = layer.sublayers.firstObject;
    if (layer == nil || videoLayer == nil ||
        ![videoLayer.magnificationFilter isEqualToString:kCAFilterNearest] ||
        ![videoLayer.minificationFilter isEqualToString:kCAFilterNearest] ||
        !CGRectEqualToRect(actual, test->expectedRect)) {
      return fail("DMG aspect fit at wide and tall backing scales");
    }
    size_t pixelWidth = 0U;
    size_t pixelHeight = 0U;
    NSData *capture = capture_layer(layer, test->bounds,
                                    test->backingScale, &pixelWidth,
                                    &pixelHeight);
    if (capture == nil) {
      return fail("DMG geometry layer capture");
    }
    const uint8_t *bytes = capture.bytes;
    const size_t stride = pixelWidth * 4U;
    const size_t left = (size_t)floor((double)(actual.origin.x *
                                                test->backingScale) + 0.5);
    const size_t top = (size_t)floor((double)((test->bounds.height -
                                                actual.origin.y -
                                                actual.size.height) *
                                               test->backingScale) + 0.5);
    const size_t fittedWidth = (size_t)floor((double)(actual.size.width *
                                                       test->backingScale) +
                                              0.5);
    const size_t fittedHeight = (size_t)floor((double)(actual.size.height *
                                                        test->backingScale) +
                                               0.5);
    const size_t nearestScale = fittedWidth / width;
    if ((left > 0U && !pixel_equals(bytes, stride, 0U,
                                     pixelHeight / 2U, 0U, 0U, 0U,
                                     UINT8_MAX)) ||
        (left + fittedWidth < pixelWidth &&
         !pixel_equals(bytes, stride, left + fittedWidth,
                       pixelHeight / 2U, 0U, 0U, 0U, UINT8_MAX)) ||
        (top > 0U && !pixel_equals(bytes, stride, pixelWidth / 2U,
                                    0U, 0U, 0U, 0U, UINT8_MAX)) ||
        (top + fittedHeight < pixelHeight &&
         !pixel_equals(bytes, stride, pixelWidth / 2U,
                       top + fittedHeight, 0U, 0U, 0U, UINT8_MAX))) {
      return fail("DMG fitted image keeps black letterboxing");
    }
    const size_t sampleX = left + fittedWidth / 2U;
    const size_t sampleY = top + fittedHeight / 2U;
    const size_t nearestX = left + 10U * nearestScale;
    const size_t nearestY = top + 11U * nearestScale;
    if (nearestScale == 0U || sampleX >= pixelWidth ||
        sampleY >= pixelHeight || nearestX + nearestScale > pixelWidth ||
        nearestY + nearestScale > pixelHeight) {
      return fail("DMG fitted image remains in bounds");
    }
    for (size_t dy = 0U; dy < nearestScale; ++dy) {
      for (size_t dx = 0U; dx < nearestScale; ++dx) {
        if (!pixel_equals(bytes, stride, nearestX + dx, nearestY + dy,
                          expected[1][0], expected[1][1], expected[1][2],
                          expected[1][3])) {
          return fail("DMG nearest-neighbor blocks preserve literal shade");
        }
      }
    }
  }
  return EXIT_SUCCESS;
}

static int check_geometry_capture(void) {
  NSUInteger literalX[sizeof(kLiteralColors) / sizeof(kLiteralColors[0])] = {0};
  NSMutableData *raw = make_test_indices((NSUInteger)LFDisplayWidth, literalX);
  LFDisplaySurface *surface = [LFDisplayAdapter
      surfaceForRawIndices:raw
                  rowBytes:(NSUInteger)LFDisplayWidth
                generation:80U];
  struct CaptureCase {
    CGSize view;
    CGFloat scale;
    CGFloat x;
    CGFloat y;
    CGFloat width;
    CGFloat height;
  };
  static const struct CaptureCase cases[] = {
      {{320.0, 242.0}, 1.0, 0.0, 0.0, 320.0, 242.0},
      {{640.0, 500.0}, 1.0, 0.0, 8.0, 640.0, 484.0},
      {{641.0, 500.0}, 1.0, 0.0, 8.0, 640.0, 484.0},
      {{400.0, 242.0}, 1.0, 40.0, 0.0, 320.0, 242.0},
      {{320.0, 300.0}, 1.0, 0.0, 29.0, 320.0, 242.0},
      {{320.0, 242.0}, 2.0, 0.0, 0.0, 320.0, 242.0},
      {{321.0, 251.0}, 2.0, 0.5, 4.5, 320.0, 242.0},
      {{200.0, 151.0}, 1.0, 0.0, 0.0, 200.0, 151.0},
      {{200.0, 151.0}, 2.0, 20.0, 15.0, 160.0, 121.0},
      {{400.0, 242.0}, 2.0, 40.0, 0.0, 320.0, 242.0},
      {{320.0, 300.0}, 2.0, 0.0, 29.0, 320.0, 242.0},
  };
  if (surface == nil) {
    return fail("geometry fixture surface");
  }
  for (size_t caseIndex = 0U;
       caseIndex < sizeof(cases) / sizeof(cases[0]); ++caseIndex) {
    const struct CaptureCase *test = &cases[caseIndex];
    CGRect videoRect = CGRectZero;
    CALayer *layer = make_display_layer(surface, test->view, test->scale,
                                        &videoRect);
    size_t pixelWidth = 0U;
    size_t pixelHeight = 0U;
    NSData *capture = capture_layer(layer, test->view, test->scale,
                                   &pixelWidth, &pixelHeight);
    const size_t expectedPixelWidth =
        (size_t)floor((double)(test->view.width * test->scale) + 0.5);
    const size_t expectedPixelHeight =
        (size_t)floor((double)(test->view.height * test->scale) + 0.5);
    if (layer == nil || capture == nil ||
        pixelWidth != expectedPixelWidth ||
        pixelHeight != expectedPixelHeight ||
        !close_enough(videoRect.origin.x, test->x) ||
        !close_enough(videoRect.origin.y, test->y) ||
        !close_enough(videoRect.size.width, test->width) ||
        !close_enough(videoRect.size.height, test->height)) {
      (void)fprintf(stderr,
                    "host_display: actual geometry capture case=%lu bounds=%.2fx%.2f scale=%.1f rect=%.2fx%.2f+%.2f+%.2f\n",
                    (unsigned long)caseIndex, test->view.width,
                    test->view.height, test->scale, videoRect.size.width,
                    videoRect.size.height, videoRect.origin.x,
                    videoRect.origin.y);
      return EXIT_FAILURE;
    }

    const uint8_t *bytes = capture.bytes;
    const size_t stride = pixelWidth * 4U;
    const size_t left =
        (size_t)floor((double)(videoRect.origin.x * test->scale) + 0.5);
    const size_t top = (size_t)floor(
        (double)((test->view.height - videoRect.origin.y -
                  videoRect.size.height) *
                 test->scale) +
        0.5);
    const size_t contentWidth =
        (size_t)floor((double)(videoRect.size.width * test->scale) + 0.5);
    const size_t contentHeight =
        (size_t)floor((double)(videoRect.size.height * test->scale) + 0.5);
    if (!pixel_equals(bytes, stride, left, top, 58U, 43U, 0U, UINT8_MAX) ||
        !pixel_equals(bytes, stride, left + contentWidth - 1U, top, 102U,
                      40U, 0U, UINT8_MAX) ||
        !pixel_equals(bytes, stride, left, top + contentHeight - 1U, 132U,
                      39U, 0U, UINT8_MAX) ||
        !pixel_equals(bytes, stride, left + contentWidth - 1U,
                      top + contentHeight - 1U, 148U, 45U, 65U, UINT8_MAX)) {
      (void)fprintf(stderr,
                    "host_display: geometry edge-color mismatch case=%lu left=%lu top=%lu extent=%lux%lu\n",
                    (unsigned long)caseIndex, (unsigned long)left,
                    (unsigned long)top, (unsigned long)contentWidth,
                    (unsigned long)contentHeight);
      return EXIT_FAILURE;
    }
    if (left > 0U &&
        !pixel_equals(bytes, stride, 0U, pixelHeight / 2U, 0U, 0U, 0U,
                      UINT8_MAX)) {
      return fail("horizontal letterbox is opaque black");
    }
    if (left + contentWidth < pixelWidth &&
        !pixel_equals(bytes, stride, left + contentWidth,
                      pixelHeight / 2U, 0U, 0U, 0U, UINT8_MAX)) {
      return fail("horizontal trailing letterbox is opaque black");
    }
    if (top > 0U &&
        !pixel_equals(bytes, stride, pixelWidth / 2U, 0U, 0U, 0U, 0U,
                      UINT8_MAX)) {
      return fail("vertical letterbox is opaque black");
    }
    if (top + contentHeight < pixelHeight &&
        !pixel_equals(bytes, stride, pixelWidth / 2U,
                      top + contentHeight, 0U, 0U, 0U, UINT8_MAX)) {
      return fail("vertical trailing letterbox is opaque black");
    }

    if (contentWidth % LFDisplayWidth == 0U &&
        contentHeight % LFDisplayHeight == 0U &&
        contentWidth / LFDisplayWidth ==
            contentHeight / LFDisplayHeight) {
      const size_t block = contentWidth / LFDisplayWidth;
      if (block > 1U) {
        for (size_t index = 0U;
             index < sizeof(kLiteralColors) / sizeof(kLiteralColors[0]);
             ++index) {
          const LiteralColor *color = &kLiteralColors[index];
          const size_t x = left + literalX[index] * block;
          const size_t y = top + 10U * block;
          for (size_t dy = 0U; dy < block; ++dy) {
            for (size_t dx = 0U; dx < block; ++dx) {
              if (!pixel_equals(bytes, stride, x + dx, y + dy,
                                color->red, color->green, color->blue,
                                UINT8_MAX)) {
                return fail("nearest filtering preserves backing pixel blocks");
              }
            }
          }
        }
      }
    }
  }
  return EXIT_SUCCESS;
}

static int check_pal_surface_final_row(void) {
  const NSUInteger width = 320U;
  const NSUInteger height = 292U;
  NSMutableData *raw = [NSMutableData dataWithLength:width * height];
  memset(raw.mutableBytes, 0x33, raw.length);
  LFDisplaySurface *surface = [LFDisplayAdapter
      surfaceForRawIndices:raw
                     width:width
                    height:height
                  rowBytes:width
                generation:291U];
  if (surface == nil || surface.width != width || surface.height != height ||
      surface.rgbaBytes.length != width * height * 4U ||
      surface.generation != 291U) {
    return fail("PAL surface keeps 320x292 extent");
  }
  const uint8_t *rgba = surface.rgbaBytes.bytes;
  static const struct {
    NSUInteger x;
    NSUInteger y;
  } samples[] = {{0U, 0U}, {160U, 146U}, {319U, 291U}};
  for (size_t index = 0U; index < sizeof(samples) / sizeof(samples[0]);
       ++index) {
    const size_t offset = samples[index].y * (size_t)surface.bytesPerRow +
                          samples[index].x * 4U;
    if (!pixel_equals(rgba, surface.bytesPerRow, samples[index].x,
                      samples[index].y, 132U, 39U, 0U, UINT8_MAX)) {
      (void)fprintf(stderr,
                    "host_display: PAL literal sample=%zu offset=%zu\n",
                    index, offset);
      return fail("PAL first, interior and y=291 converted pixels");
    }
  }

  NSMutableData *truncatedRaw =
      [NSMutableData dataWithLength:width * (NSUInteger)LFDisplayHeight];
  memset(truncatedRaw.mutableBytes, 0x33, truncatedRaw.length);
  if ([LFDisplayAdapter surfaceForRawIndices:truncatedRaw
                                        width:width
                                       height:height
                                     rowBytes:width
                                   generation:292U] != nil) {
    return fail("242-row negative control rejected for PAL surface");
  }

  CGRect videoFrame = CGRectZero;
  CALayer *layer = make_display_layer(surface, CGSizeMake(320.0, 292.0),
                                      1.0, &videoFrame);
  size_t pixelWidth = 0U;
  size_t pixelHeight = 0U;
  NSData *capture = capture_layer(layer, CGSizeMake(320.0, 292.0), 1.0,
                                 &pixelWidth, &pixelHeight);
  if (capture == nil || pixelWidth != width || pixelHeight != height ||
      !close_enough(videoFrame.origin.x, 0.0) ||
      !close_enough(videoFrame.origin.y, 0.0) ||
      !close_enough(videoFrame.size.width, 320.0) ||
      !close_enough(videoFrame.size.height, 292.0)) {
    return fail("PAL production layer geometry preserves 320x292");
  }
  const uint8_t *captured = capture.bytes;
  if (!pixel_equals(captured, pixelWidth * 4U, 0U, 0U, 132U, 39U, 0U,
                    UINT8_MAX) ||
      !pixel_equals(captured, pixelWidth * 4U, 319U, 291U, 132U, 39U, 0U,
                    UINT8_MAX)) {
    return fail("PAL final-row literal survives layer capture");
  }
  NSMutableData *omittedLastRow = [capture mutableCopy];
  ((uint8_t *)omittedLastRow.mutableBytes)[291U * pixelWidth * 4U + 319U * 4U]
      ^= UINT8_C(0x01);
  if (pixel_equals(omittedLastRow.bytes, pixelWidth * 4U, 319U, 291U,
                   132U, 39U, 0U, UINT8_MAX)) {
    return fail("y=291 omission negative control detected");
  }
  return EXIT_SUCCESS;
}

static BOOL wait_owner_barrier(LFHostSession *session) {
  dispatch_semaphore_t barrier = dispatch_semaphore_create(0);
  [session barrierOwnerForTesting:^{ dispatch_semaphore_signal(barrier); }];
  return wait_semaphore(barrier, 2.0);
}

static int check_startup_layer_and_mailbox(NSString *fixturePath) {
  dispatch_queue_t callbackQueue =
      dispatch_queue_create("org.libfuturo.host.display-callbacks",
                            DISPATCH_QUEUE_SERIAL);
  dispatch_semaphore_t releaseCallbacks = dispatch_semaphore_create(0);
  dispatch_semaphore_t firstAdvance = dispatch_semaphore_create(0);
  dispatch_semaphore_t frameDelivered = dispatch_semaphore_create(0);
  dispatch_semaphore_t openFinished = dispatch_semaphore_create(0);
  dispatch_semaphore_t stopFinished = dispatch_semaphore_create(0);
  NSObject *stateLock = [[NSObject alloc] init];
  __block uint64_t fakeNow = UINT64_C(1000000000);
  __block LFHostFrame *firstFrameSnapshot = nil;
  __block LFHostFrame *deliveredFrame = nil;
  __block NSData *firstRaw = nil;
  __block NSUInteger publishedFrames = 0U;
  __block NSUInteger scheduledInvalidations = 0U;
  __block NSUInteger deliveredFrames = 0U;
  __block NSUInteger openCompleted = 0U;
  LFHostClock clock = ^uint64_t{
    @synchronized(stateLock) {
      return fakeNow;
    }
  };
  LFHostSessionObserver observer = ^(LFHostSessionEvent event,
                                     LFHostFrame *frame,
                                     NSData *audioSamples,
                                     NSUInteger audioCapacity,
                                     uint32_t inputButtons) {
    (void)audioSamples;
    (void)audioCapacity;
    (void)inputButtons;
    @synchronized(stateLock) {
      if (event == LFHostSessionEventAdvanceFinished && frame != nil) {
        if (publishedFrames == 0U) {
          firstFrameSnapshot = frame;
          firstRaw = [frame.rawIndices copy];
        }
        ++publishedFrames;
        dispatch_semaphore_signal(firstAdvance);
      } else if (event == LFHostSessionEventFrameInvalidationScheduled) {
        ++scheduledInvalidations;
      }
    }
  };
  dispatch_async(callbackQueue, ^{
    (void)dispatch_semaphore_wait(releaseCallbacks, DISPATCH_TIME_FOREVER);
  });
  LFHostSession *session = [[LFHostSession alloc]
      initWithFrameHandler:^(LFHostFrame *frame) {
        @synchronized(stateLock) {
          deliveredFrame = frame;
          ++deliveredFrames;
        }
        dispatch_semaphore_signal(frameDelivered);
      }
        callbackQueue:callbackQueue
                clock:clock
             observer:observer];
  if (![session enableManualTimerDeliveryForTesting]) {
    return fail("manual display mailbox timer setup");
  }
#if defined(LF_HOST_PROFILE_PAL)
  [session setInputButtons:0U];
#else
  [session setInputButtons:UINT32_C(0x0001)];
#endif
  [session openContentAtPath:fixturePath
                  completion:^(BOOL success, NSError *error) {
                    (void)error;
                    @synchronized(stateLock) {
                      openCompleted = success ? 1U : 2U;
                    }
                    dispatch_semaphore_signal(openFinished);
                  }];
  if (!wait_semaphore(firstAdvance, 5.0)) {
    dispatch_semaphore_signal(releaseCallbacks);
    return fail("installed Muhtari startup frame");
  }
  [session startSteadyUpdatesWithCompletion:^(BOOL success, NSError *error) {
    (void)success;
    (void)error;
  }];
  if (!wait_owner_barrier(session)) {
    dispatch_semaphore_signal(releaseCallbacks);
    return fail("manual display scheduler start");
  }
  for (NSUInteger frame = 0U; frame < 3U; ++frame) {
    @synchronized(stateLock) {
#if defined(LF_HOST_PROFILE_PAL)
      fakeNow += UINT64_C(21000000);
#else
      fakeNow += UINT64_C(17000000);
#endif
    }
    [session deliverTimerForTestingWithCompletion:nil];
    if (!wait_owner_barrier(session)) {
      dispatch_semaphore_signal(releaseCallbacks);
      return fail("manual display frame delivery");
    }
  }
#if defined(LF_HOST_PROFILE_PAL)
  @synchronized(stateLock) {
    const BOOL validPalFrame = firstRaw != nil &&
        firstRaw.length == LF_MUHTARI_PAL_ORACLE_VIDEO_WIDTH *
                               LF_MUHTARI_PAL_ORACLE_VIDEO_HEIGHT &&
        firstFrameSnapshot.displaySurface.width ==
            LF_MUHTARI_PAL_ORACLE_VIDEO_WIDTH &&
        firstFrameSnapshot.displaySurface.height ==
            LF_MUHTARI_PAL_ORACLE_VIDEO_HEIGHT;
    if (publishedFrames != 4U || scheduledInvalidations != 1U ||
        !validPalFrame) {
      dispatch_semaphore_signal(releaseCallbacks);
      (void)fprintf(stderr,
                    "host_display: PAL mailbox frames=%lu invalidations=%lu raw=%lu surface=%lux%lu first=%d\n",
                    (unsigned long)publishedFrames,
                    (unsigned long)scheduledInvalidations,
                    (unsigned long)firstRaw.length,
                    (unsigned long)(firstFrameSnapshot != nil
                                        ? firstFrameSnapshot.displaySurface.width
                                        : 0U),
                    (unsigned long)(firstFrameSnapshot != nil
                                        ? firstFrameSnapshot.displaySurface.height
                                        : 0U),
                    firstRaw != nil);
      return fail("PAL mailbox retains a complete 320x292 frame");
    }
    const uint8_t *raw = firstRaw.bytes;
    static const size_t rows[] = {0U, 146U, 291U};
    static const size_t columns[] = {0U, 160U, 319U};
    for (size_t point = 0U; point < sizeof(rows) / sizeof(rows[0]); ++point) {
      if (raw[rows[point] * LF_MUHTARI_PAL_ORACLE_VIDEO_WIDTH +
              columns[point]] != LF_MUHTARI_PAL_ORACLE_BACKGROUND) {
        dispatch_semaphore_signal(releaseCallbacks);
        (void)fprintf(stderr,
                      "host_display: PAL raw sample=%zu,%zu value=%02x expected=%02x\n",
                      columns[point], rows[point],
                      raw[rows[point] * LF_MUHTARI_PAL_ORACLE_VIDEO_WIDTH +
                          columns[point]],
                      LF_MUHTARI_PAL_ORACLE_BACKGROUND);
        return fail("PAL independent raw literals include y=291");
      }
    }
  }
#else
  @synchronized(stateLock) {
    if (publishedFrames != 4U || scheduledInvalidations != 1U ||
        firstRaw == nil ||
        !lf_muhtari_oracle_first_image(firstRaw.bytes, (size_t)LFDisplayWidth,
                                       UINT8_C(0x11))) {
      dispatch_semaphore_signal(releaseCallbacks);
      (void)fprintf(stderr,
                    "host_display: mailbox history frames=%lu invalidations=%lu raw=%d image=%d\n",
                    (unsigned long)publishedFrames,
                    (unsigned long)scheduledInvalidations, firstRaw != nil,
                    firstRaw != nil &&
                        lf_muhtari_oracle_first_image(
                            firstRaw.bytes, (size_t)LFDisplayWidth,
                            UINT8_C(0x11)));
      return fail("stalled callback queue keeps one newest-frame invalidation");
    }
  }

  /* Calibrate the independent raw comparator with a deliberate wrong index. */
  NSMutableData *wrongRaw = [firstRaw mutableCopy];
  ((uint8_t *)wrongRaw.mutableBytes)
      [LF_MUHTARI_ORACLE_FIRST_BACKGROUND_ROW * LFDisplayWidth +
       LF_MUHTARI_ORACLE_FIRST_CHANGED_PIXEL] ^= UINT8_C(0x01);
  if (lf_muhtari_oracle_first_image(wrongRaw.bytes, (size_t)LFDisplayWidth,
                                    UINT8_C(0x11))) {
    dispatch_semaphore_signal(releaseCallbacks);
    return fail("raw negative control must be detected");
  }
#endif

  dispatch_semaphore_signal(releaseCallbacks);
  if (!wait_semaphore(frameDelivered, 5.0) ||
      !wait_semaphore(openFinished, 5.0)) {
    return fail("latest immutable frame and open completion delivery");
  }
  @synchronized(stateLock) {
    if (openCompleted != 1U || deliveredFrames != 1U ||
        deliveredFrame == nil || deliveredFrame.sequence != 4U ||
        firstFrameSnapshot == nil ||
        ![firstFrameSnapshot.rawIndices isEqualToData:firstRaw]) {
      return fail("latest generation replaces stalled frame notifications");
    }
  }
#if defined(LF_HOST_PROFILE_PAL)
  if (deliveredFrame.rawIndices.length !=
          (NSUInteger)LF_MUHTARI_PAL_ORACLE_VIDEO_WIDTH *
              (NSUInteger)LF_MUHTARI_PAL_ORACLE_VIDEO_HEIGHT ||
      deliveredFrame.displaySurface.width !=
          (NSUInteger)LF_MUHTARI_PAL_ORACLE_VIDEO_WIDTH ||
      deliveredFrame.displaySurface.height !=
          (NSUInteger)LF_MUHTARI_PAL_ORACLE_VIDEO_HEIGHT) {
    return fail("independent PAL startup raw image extent");
  }
  LFDisplaySurface *startupSurface = firstFrameSnapshot.displaySurface;
  const uint8_t *startupRGBA = startupSurface.rgbaBytes.bytes;
  const size_t startupStride = (size_t)startupSurface.bytesPerRow;
  static const size_t palRows[] = {0U, 146U, 291U};
  static const size_t palColumns[] = {0U, 160U, 319U};
  for (size_t point = 0U; point < sizeof(palRows) / sizeof(palRows[0]);
       ++point) {
    if (!pixel_equals(startupRGBA, startupStride, palColumns[point],
                      palRows[point], 132U, 39U, 0U, UINT8_MAX)) {
      return fail("PAL raw/surface literal at first, interior and final row");
    }
  }
  NSMutableData *omittedRaw = [firstRaw mutableCopy];
  ((uint8_t *)omittedRaw.mutableBytes)[291U * 320U + 319U] ^= UINT8_C(0x01);
  if (((const uint8_t *)omittedRaw.bytes)[291U * 320U + 319U] ==
      LF_MUHTARI_PAL_ORACLE_BACKGROUND) {
    return fail("PAL y=291 raw negative control is detected");
  }

  for (NSUInteger scale = 1U; scale <= 2U; ++scale) {
    const CGSize viewSize = CGSizeMake(320.0, 292.0);
    CGRect destination = CGRectZero;
    CALayer *layer = make_display_layer(startupSurface, viewSize,
                                        (CGFloat)scale, &destination);
    size_t pixelWidth = 0U;
    size_t pixelHeight = 0U;
    NSData *capture = capture_layer(layer, viewSize, (CGFloat)scale,
                                   &pixelWidth, &pixelHeight);
    if (capture == nil || pixelWidth != 320U * scale ||
        pixelHeight != 292U * scale ||
        !close_enough(destination.origin.x, 0.0) ||
        !close_enough(destination.origin.y, 0.0) ||
        !close_enough(destination.size.width, 320.0) ||
        !close_enough(destination.size.height, 292.0)) {
      return fail("PAL captured layer preserves full 320x292 geometry");
    }
    const uint8_t *pixels = capture.bytes;
    const size_t stride = pixelWidth * 4U;
    for (size_t y = 0U; y < 292U; ++y) {
      for (size_t x = 0U; x < 320U; ++x) {
        const size_t px = x * scale + (scale == 2U ? 1U : 0U);
        const size_t py = y * scale + (scale == 2U ? 1U : 0U);
        if (!pixel_equals(pixels, stride, px, py, 132U, 39U, 0U,
                          UINT8_MAX)) {
          return fail("PAL captured layer retains every independent row");
        }
      }
    }
  }
#else
  if (!lf_muhtari_oracle_first_image(firstRaw.bytes,
                                     (size_t)LFDisplayWidth,
                                     UINT8_C(0x11)) ||
      deliveredFrame.rawIndices.length !=
          (NSUInteger)LFDisplayWidth * (NSUInteger)LFDisplayHeight) {
    return fail("independent startup raw image oracle");
  }
  LFDisplaySurface *startupSurface = firstFrameSnapshot.displaySurface;
  const uint8_t *startupRGBA = startupSurface.rgbaBytes.bytes;
  const size_t startupStride = (size_t)startupSurface.bytesPerRow;
  if (!pixel_equals(startupRGBA, startupStride, 0U, 0U, 0U, 0U, 0U,
                    UINT8_MAX) ||
      !pixel_equals(startupRGBA, startupStride, 64U, 224U, 58U, 43U, 0U,
                    UINT8_MAX) ||
      !pixel_equals(startupRGBA, startupStride, 63U, 224U, 0U, 0U, 0U,
                    UINT8_MAX) ||
      !pixel_equals(startupRGBA, startupStride, 319U, 241U, 58U, 43U, 0U,
                    UINT8_MAX)) {
    return fail("literal partial-startup colors remain visible");
  }

  for (NSUInteger scale = 1U; scale <= 2U; ++scale) {
    const CGSize viewSize = CGSizeMake(320.0, 242.0);
    CALayer *layer = make_display_layer(startupSurface, viewSize,
                                        (CGFloat)scale, NULL);
    size_t pixelWidth = 0U;
    size_t pixelHeight = 0U;
    NSData *capture = capture_layer(layer, viewSize, (CGFloat)scale,
                                   &pixelWidth, &pixelHeight);
    if (capture == nil || pixelWidth != 320U * scale ||
        pixelHeight != 242U * scale) {
      return fail("actual startup surface capture");
    }
    const uint8_t *pixels = capture.bytes;
    const size_t stride = pixelWidth * 4U;
    for (size_t y = 0U; y < (size_t)LFDisplayHeight; ++y) {
      for (size_t x = 0U; x < (size_t)LFDisplayWidth; ++x) {
        const BOOL changed =
            y > LF_MUHTARI_ORACLE_FIRST_BACKGROUND_ROW ||
            (y == LF_MUHTARI_ORACLE_FIRST_BACKGROUND_ROW &&
             x >= LF_MUHTARI_ORACLE_FIRST_CHANGED_PIXEL);
        const uint8_t red = changed ? 58U : 0U;
        const uint8_t green = changed ? 43U : 0U;
        const size_t px = x * scale + (scale == 2U ? 1U : 0U);
        const size_t py = y * scale + (scale == 2U ? 1U : 0U);
        if (!pixel_equals(pixels, stride, px, py, red, green, 0U,
                          UINT8_MAX)) {
          (void)fprintf(stderr,
                        "host_display: startup capture mismatch scale=%lu at=%lu,%lu raw=%02x\n",
                        (unsigned long)scale, (unsigned long)x,
                        (unsigned long)y,
                        ((const uint8_t *)deliveredFrame.rawIndices.bytes)
                            [y * (size_t)LFDisplayWidth + x]);
          return EXIT_FAILURE;
        }
      }
    }
  }

  /* Calibrate the RGB comparator against an intentionally swapped channel. */
  const uint8_t *warm = startupRGBA +
      (size_t)LF_MUHTARI_ORACLE_FIRST_BACKGROUND_ROW * startupStride +
      (size_t)LF_MUHTARI_ORACLE_FIRST_CHANGED_PIXEL * 4U;
  if (!pixel_equals(warm, 4U, 0U, 0U, 58U, 43U, 0U, UINT8_MAX) ||
      pixel_equals(warm, 4U, 0U, 0U, 0U, 43U, 58U, UINT8_MAX)) {
    return fail("RGB negative control and channel order");
  }
#endif
  [session stopWithCompletion:^{ dispatch_semaphore_signal(stopFinished); }];
  if (!wait_semaphore(stopFinished, 5.0)) {
    return fail("display mailbox session cleanup");
  }
  return EXIT_SUCCESS;
}

#if defined(LF_HOST_DUAL_PROFILE)
static BOOL dmg_surface_matches_fixture(LFHostFrame *frame) {
  static const uint8_t expected[4][3] = {
      {0xE0U, 0xF8U, 0xD0U},
      {0x88U, 0xC0U, 0x70U},
      {0x34U, 0x68U, 0x56U},
      {0x08U, 0x18U, 0x20U},
  };
  if (frame == nil || frame.rawIndices.length != 160U * 144U ||
      frame.displaySurface.width != 160U ||
      frame.displaySurface.height != 144U ||
      frame.displaySurface.bytesPerRow != 160U * 4U ||
      frame.displaySurface.rgbaBytes.length != 160U * 144U * 4U ||
      !lf_gabbaboy_frame_matches_base(frame.rawIndices.bytes, 160U)) {
    return NO;
  }
  const uint8_t *indices = frame.rawIndices.bytes;
  const uint8_t *rgba = frame.displaySurface.rgbaBytes.bytes;
  for (size_t offset = 0U; offset < 160U * 144U; ++offset) {
    const uint8_t shade = indices[offset];
    if (shade >= 4U || rgba[offset * 4U] != expected[shade][0] ||
        rgba[offset * 4U + 1U] != expected[shade][1] ||
        rgba[offset * 4U + 2U] != expected[shade][2] ||
        rgba[offset * 4U + 3U] != UINT8_MAX) {
      return NO;
    }
  }
  return YES;
}

static int check_dmg_selected_session(NSString *fixturePath) {
  dispatch_queue_t callbackQueue = dispatch_queue_create(
      "org.libfuturo.host.dmg-display.callbacks", DISPATCH_QUEUE_SERIAL);
  dispatch_semaphore_t frameReady = dispatch_semaphore_create(0);
  dispatch_semaphore_t openFinished = dispatch_semaphore_create(0);
  dispatch_semaphore_t stopFinished = dispatch_semaphore_create(0);
  __block BOOL frameValid = NO;
  __block BOOL opened = NO;
  LFHostSessionObserver observer = ^(LFHostSessionEvent event,
                                     LFHostFrame *frame,
                                     NSData *audioSamples,
                                     NSUInteger audioCapacity,
                                     uint32_t inputButtons) {
    (void)audioSamples;
    (void)audioCapacity;
    (void)inputButtons;
    if (event == LFHostSessionEventAdvanceFinished && frame != nil) {
      frameValid = dmg_surface_matches_fixture(frame);
      dispatch_semaphore_signal(frameReady);
    }
  };
  LFHostSession *session = [[LFHostSession alloc]
      initWithFrameHandler:^(LFHostFrame *frame) { (void)frame; }
        callbackQueue:callbackQueue
                clock:nil
             observer:observer];
  if (session == nil || ![session enableManualTimerDeliveryForTesting]) {
    return fail("DMG installed display session construction");
  }
  [session openSelectedContentAtPath:fixturePath
                          completion:^(BOOL success, NSError *error) {
    (void)error;
    opened = success;
    dispatch_semaphore_signal(openFinished);
  }];
  const BOOL openDone = dispatch_semaphore_wait(
      openFinished,
      dispatch_time(DISPATCH_TIME_NOW, (int64_t)(5U * NSEC_PER_SEC))) == 0;
  const BOOL frameDone = dispatch_semaphore_wait(
      frameReady,
      dispatch_time(DISPATCH_TIME_NOW, (int64_t)(5U * NSEC_PER_SEC))) == 0;
  const BOOL selectedDMG =
      session.selectedProfileKind == LFHostProfileKindDMG;
  [session stopWithCompletion:^{ dispatch_semaphore_signal(stopFinished); }];
  const BOOL stopped = dispatch_semaphore_wait(
      stopFinished,
      dispatch_time(DISPATCH_TIME_NOW, (int64_t)(5U * NSEC_PER_SEC))) == 0;
  if (!openDone || !opened || !frameDone || !frameValid || !selectedDMG ||
      !stopped) {
    return fail("selected DMG session publishes independent raw and literal RGBA shades");
  }
  return EXIT_SUCCESS;
}
#endif

int main(int argc, char **argv) {
#if defined(LF_HOST_EXPERIMENTAL_NES)
  if (argc == 2 && strcmp(argv[1], "--nes-display") == 0) {
    @autoreleasepool {
      if (check_nes_rgb_surface() != EXIT_SUCCESS) return EXIT_FAILURE;
      (void)puts("host_nes_display: rgb24=padded-asymmetric literal=opaque geometry=fit malformed=extent,stride,overflow-rejected result=pass");
      return EXIT_SUCCESS;
    }
  }
#endif
#if defined(LF_HOST_DUAL_PROFILE)
  if (argc == 3 && strcmp(argv[1], "--dmg-display") == 0) {
    @autoreleasepool {
      if (check_dmg_literal_palette_and_geometry() != EXIT_SUCCESS ||
          check_dmg_selected_session(
              [NSString stringWithUTF8String:argv[2]]) != EXIT_SUCCESS) {
        return EXIT_FAILURE;
      }
      (void)printf("host_dmg_display: actual-profile=pass literal=pass geometry=wide,tall-scale1,2 letterbox=black nearest=pass raw-control=detected result=pass\n");
      return EXIT_SUCCESS;
    }
  }
#endif
  if (argc != 2) {
    (void)fprintf(stderr, "usage: host_display <generated-fixture.a78>\n");
    return EXIT_FAILURE;
  }
  @autoreleasepool {
#if defined(LF_HOST_EXPERIMENTAL_NES)
    if (check_nes_rgb_surface() != EXIT_SUCCESS) return EXIT_FAILURE;
#endif
    if (check_literal_surface_and_layer() != EXIT_SUCCESS ||
        check_geometry() != EXIT_SUCCESS ||
        check_geometry_capture() != EXIT_SUCCESS ||
        check_dmg_literal_palette_and_geometry() != EXIT_SUCCESS ||
        check_pal_surface_final_row() != EXIT_SUCCESS ||
        check_startup_layer_and_mailbox(
            [NSString stringWithUTF8String:argv[1]]) != EXIT_SUCCESS) {
      return EXIT_FAILURE;
    }
#if defined(LF_HOST_PROFILE_PAL)
    (void)printf("host_display: profile=muhtari-pal-v1 rows=0,146,291 "
                 "surface=rgba8 capture=layer-scale1,2 geometry=320x292 "
                 "raw-control=detected truncation-control=detected result=pass\n");
#else
    (void)printf(
        "host_display: indices=13 channels=RGBA8 alpha=opaque raw=unchanged startup=partial capture=layer-scale1,2 geometry=fit,letterbox,nonmultiple,downscale,nearest mailbox=latest,one-invalidation raw-control=detected rgb-control=detected result=pass\n");
#endif
    return EXIT_SUCCESS;
  }
}
