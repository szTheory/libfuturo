/* SPDX-License-Identifier: Apache-2.0 AND MIT AND BSD-3-Clause
 * The warm NTSC palette is copied from Muhtari's MIT transcription of the
 * BSD-3-Clause MAME palette source. See NOTICE-palette.md.
 */
#include <libfuturo/libfuturo.h>

#include <emscripten/emscripten.h>

#include <stddef.h>
#include <stdint.h>
#include <string.h>

#define LFWEB_VIDEO_WIDTH 320U
#define LFWEB_VIDEO_HEIGHT 242U
#define LFWEB_VIDEO_STRIDE 320U
#define LFWEB_VIDEO_SIZE (LFWEB_VIDEO_STRIDE * LFWEB_VIDEO_HEIGHT)
#define LFWEB_RGBA_SIZE (LFWEB_VIDEO_WIDTH * LFWEB_VIDEO_HEIGHT * 4U)
#define LFWEB_AUDIO_CAPACITY 801U
#define LFWEB_MAX_CONTENT_BYTES 1048704U
#define LFWEB_SUPPORTED_INPUT UINT32_C(0x0003F3F3)

static const uint32_t lfweb_warm_ntsc_palette[256] = {
    0x000000, 0x1e1e1e, 0x333333, 0x454545, 0x575757, 0x676767, 0x767676,
    0x858585, 0x939393, 0xa1a1a1, 0xafafaf, 0xbcbcbc, 0xc9c9c9, 0xd6d6d6,
    0xe3e3e3, 0xefefef, 0x271500, 0x3a2b00, 0x4c3e00, 0x5d5000, 0x6d6100,
    0x7c7000, 0x8b7f00, 0x998e00, 0xa79c17, 0xb4aa2d, 0xc2b740, 0xcfc452,
    0xdbd162, 0xe8de72, 0xf4ea81, 0xfff78f, 0x450000, 0x561000, 0x662800,
    0x763b00, 0x854d00, 0x935e00, 0xa16e00, 0xaf7d11, 0xbc8c28, 0xc99a3c,
    0xd6a84e, 0xe3b55f, 0xefc26e, 0xfbcf7e, 0xffdc8c, 0xffe89a, 0x550000,
    0x650000, 0x750f00, 0x842700, 0x923b00, 0xa04c16, 0xae5d2c, 0xbb6d3f,
    0xc87c51, 0xd58b61, 0xe29971, 0xeea780, 0xfab58f, 0xffc29d, 0xffcfaa,
    0xffdbb8, 0x570000, 0x670000, 0x770018, 0x85172e, 0x942d41, 0xa24052,
    0xaf5163, 0xbd6273, 0xca7282, 0xd78190, 0xe38f9e, 0xef9dac, 0xfcabb9,
    0xffb8c6, 0xffc6d3, 0xffd2e0, 0x4a0035, 0x5b0047, 0x6b0059, 0x7a1169,
    0x892878, 0x973c87, 0xa54e95, 0xb35ea3, 0xc06eb1, 0xcd7dbe, 0xda8ccb,
    0xe69ad8, 0xf2a8e4, 0xffb6f1, 0xffc3fd, 0xffd0ff, 0x2f0067, 0x420077,
    0x530086, 0x641994, 0x732fa2, 0x8242b0, 0x9153bd, 0x9f64ca, 0xad73d7,
    0xba82e3, 0xc791f0, 0xd49ffc, 0xe0acff, 0xedbaff, 0xf9c7ff, 0xffd4ff,
    0x000083, 0x1d0092, 0x3214a0, 0x452bad, 0x563ebb, 0x6650c8, 0x7660d5,
    0x8570e1, 0x937fee, 0xa18efa, 0xaf9cff, 0xbcaaff, 0xc9b7ff, 0xd6c4ff,
    0xe2d1ff, 0xefdeff, 0x000088, 0x001697, 0x062da5, 0x2140b2, 0x3551bf,
    0x4862cc, 0x5971d9, 0x6981e6, 0x788ff2, 0x879dfe, 0x95abff, 0xa3b8ff,
    0xb1c5ff, 0xbed2ff, 0xcbdfff, 0xd8ebff, 0x001a77, 0x003086, 0x004394,
    0x0054a2, 0x1764b0, 0x2d74bd, 0x4083ca, 0x5191d7, 0x629fe3, 0x72adf0,
    0x81bafc, 0x8fc7ff, 0x9dd4ff, 0xabe1ff, 0xb8edff, 0xc6f9ff, 0x002f4f,
    0x004260, 0x005470, 0x00647f, 0x00748d, 0x1d829c, 0x3291a9, 0x459fb7,
    0x56adc4, 0x66bad1, 0x76c7de, 0x85d4ea, 0x93e1f6, 0xa1edff, 0xaff9ff,
    0xbcffff, 0x003b0d, 0x004d25, 0x005d39, 0x006d4b, 0x057c5c, 0x208b6c,
    0x35997b, 0x47a78a, 0x58b598, 0x68c2a6, 0x78cfb4, 0x86dbc1, 0x95e8ce,
    0xa3f4db, 0xb0ffe7, 0xbefff3, 0x003c00, 0x004e00, 0x005e00, 0x036e02,
    0x1f7d1e, 0x348c33, 0x469a46, 0x58a857, 0x68b667, 0x77c377, 0x86d085,
    0x94dc94, 0xa2e9a2, 0xb0f5af, 0xbdffbd, 0xcaffca, 0x003300, 0x004600,
    0x165700, 0x2c6700, 0x3f7700, 0x518500, 0x61940d, 0x71a226, 0x80af3a,
    0x8fbd4c, 0x9dca5c, 0xaad66c, 0xb8e37b, 0xc5ef8a, 0xd2fc98, 0xdeffa6,
    0x122100, 0x293500, 0x3d4800, 0x4f5900, 0x5f6900, 0x6f7800, 0x7e8700,
    0x8d9500, 0x9ba31b, 0xa9b130, 0xb6be43, 0xc3cb55, 0xd0d865, 0xdde474,
    0xe9f183, 0xf6fd92, 0x390000, 0x4b1e00, 0x5c3300, 0x6b4500, 0x7b5600,
    0x896700, 0x987600, 0xa68500, 0xb3931c, 0xc0a132, 0xcdaf44, 0xdabc55,
    0xe7c966, 0xf3d675, 0xffe384, 0xffef93,
};

static lf_instance *lfweb_instance;
static lf_profile lfweb_profile;
static uint8_t lfweb_indexed_video[LFWEB_VIDEO_SIZE];
static uint8_t lfweb_rgba_video[LFWEB_RGBA_SIZE];
static int16_t lfweb_audio[LFWEB_AUDIO_CAPACITY];
static size_t lfweb_audio_samples;

static int lfweb_profile_is_exact(void) {
  lfweb_profile = (lf_profile){.struct_size = sizeof(lfweb_profile)};
  if (lf_get_profile("muhtari-ntsc-v1", NULL, &lfweb_profile) != LF_OK) {
    return 0;
  }
  return lfweb_profile.profile_id != NULL &&
         strcmp(lfweb_profile.profile_id, "muhtari-ntsc-v1") == 0 &&
         lfweb_profile.core_id != NULL &&
         strcmp(lfweb_profile.core_id, "muhtari") == 0 &&
         lfweb_profile.build_id != NULL &&
         strcmp(lfweb_profile.build_id,
                "muhtari-d5fd241e3f4d701d73867cc2e465c56a6fe6793d") == 0 &&
         lfweb_profile.api_revision == 7U &&
         lfweb_profile.behavior_revision == 6U &&
         lfweb_profile.input_mask == LFWEB_SUPPORTED_INPUT &&
         lfweb_profile.max_work_units == 1U &&
         lfweb_profile.atomic_quantum_units == 1U &&
         lfweb_profile.max_guest_units == UINT32_MAX &&
         lfweb_profile.max_overshoot_units == 0U &&
         lfweb_profile.time_unit == LF_TIME_FRAME &&
         lfweb_profile.input_sampling == LF_INPUT_AT_ADVANCE_START &&
         lfweb_profile.video_format == LF_VIDEO_INDEX8 &&
         lfweb_profile.video_width == LFWEB_VIDEO_WIDTH &&
         lfweb_profile.video_height == LFWEB_VIDEO_HEIGHT &&
         lfweb_profile.video_bytes_per_pixel == 1U &&
         lfweb_profile.min_video_stride_bytes == LFWEB_VIDEO_STRIDE &&
         lfweb_profile.audio_encoding == LF_AUDIO_S16_NATIVE &&
         lfweb_profile.audio_layout == LF_AUDIO_INTERLEAVED &&
         lfweb_profile.audio_rate_numerator == 48000U &&
         lfweb_profile.audio_rate_denominator == 1U &&
         lfweb_profile.audio_channels == 1U &&
         lfweb_profile.max_audio_samples_per_call == LFWEB_AUDIO_CAPACITY &&
         lfweb_profile.media_extent_bytes == 0U &&
         lfweb_profile.max_content_bytes == LFWEB_MAX_CONTENT_BYTES &&
         lfweb_profile.frame_rate_numerator == 39375000U &&
         lfweb_profile.frame_rate_denominator == 656711U &&
         lfweb_profile.effective_configuration_id != NULL &&
         strcmp(lfweb_profile.effective_configuration_id,
                "muhtari-ntsc-joystick-default") == 0;
}

static int lfweb_destroy_instance(void) {
  if (lfweb_instance != NULL) {
    if (lf_destroy(&lfweb_instance) != LF_OK || lfweb_instance != NULL) {
      return -1;
    }
  }
  lfweb_audio_samples = 0U;
  return 0;
}

EMSCRIPTEN_KEEPALIVE int lfweb_player_create(void) {
  if (lfweb_destroy_instance() != 0) {
    return -4;
  }
  memset(&lfweb_profile, 0, sizeof(lfweb_profile));
  if (!lfweb_profile_is_exact()) {
    return -1;
  }
  uint32_t media_supported = 1U;
  uint32_t snapshot_supported = 1U;
  if (lf_get_capability("muhtari-ntsc-v1", NULL,
                        LF_CAP_IN_MEMORY_MEDIA_COPY,
                        &media_supported) != LF_UNSUPPORTED ||
      media_supported != 0U ||
      lf_get_capability("muhtari-ntsc-v1", NULL, LF_CAP_SNAPSHOT,
                        &snapshot_supported) != LF_UNSUPPORTED ||
      snapshot_supported != 0U) {
    return -3;
  }
  return 0;
}

EMSCRIPTEN_KEEPALIVE int lfweb_player_load(const uint8_t *content,
                                            size_t content_bytes) {
  lf_load_request request;
  lf_load_result result;
  if (lfweb_destroy_instance() != 0) {
    return -4;
  }
  if (content == NULL || content_bytes == 0U ||
      content_bytes > LFWEB_MAX_CONTENT_BYTES ||
      !lfweb_profile_is_exact()) {
    return -1;
  }
  if (lf_create("muhtari-ntsc-v1", NULL, &lfweb_instance) != LF_OK ||
      lfweb_instance == NULL) {
    (void)lfweb_destroy_instance();
    return -2;
  }
  memset(&request, 0, sizeof(request));
  request.struct_size = sizeof(request);
  request.content_data = content;
  request.content_size_bytes = content_bytes;
  request.configuration_id = NULL;
  memset(&result, 0, sizeof(result));
  result.struct_size = sizeof(result);
  if (lf_load(lfweb_instance, &request, &result) != LF_OK ||
      result.loaded != 1U || result.content_size_bytes != content_bytes ||
      result.effective_configuration_id == NULL ||
      strcmp(result.effective_configuration_id,
             "muhtari-ntsc-joystick-default") != 0) {
    (void)lfweb_destroy_instance();
    return -3;
  }
  return 0;
}

EMSCRIPTEN_KEEPALIVE int lfweb_player_advance(uint32_t buttons) {
  lf_input input;
  lf_run_request request;
  lf_run_result result;
  if (lfweb_instance == NULL || (buttons & ~LFWEB_SUPPORTED_INPUT) != 0U) {
    return -1;
  }
  memset(&input, 0, sizeof(input));
  input.struct_size = sizeof(input);
  input.buttons = buttons;
  if (lf_set_input(lfweb_instance, &input) != LF_OK) {
    return -2;
  }
  memset(lfweb_indexed_video, 0, sizeof(lfweb_indexed_video));
  memset(lfweb_audio, 0, sizeof(lfweb_audio));
  memset(&request, 0, sizeof(request));
  request.struct_size = sizeof(request);
  request.work_units = 1U;
  request.video_data = lfweb_indexed_video;
  request.video_capacity_bytes = sizeof(lfweb_indexed_video);
  request.video_stride_bytes = LFWEB_VIDEO_STRIDE;
  request.audio_data = lfweb_audio;
  request.audio_capacity_samples = LFWEB_AUDIO_CAPACITY;
  memset(&result, 0, sizeof(result));
  result.struct_size = sizeof(result);
  if (lf_advance(lfweb_instance, &request, &result) != LF_OK ||
      result.requested_units != 1U || result.actual_units != 1U ||
      result.overshoot_units != 0U || result.sampled_buttons != buttons ||
      result.stop_reason != LF_STOP_BUDGET_REACHED ||
      result.video_valid != 1U || result.audio_valid != 1U ||
      result.video_format != LF_VIDEO_INDEX8 ||
      result.video_width != LFWEB_VIDEO_WIDTH ||
      result.video_height != LFWEB_VIDEO_HEIGHT ||
      result.video_stride_bytes != LFWEB_VIDEO_STRIDE ||
      result.video_extent_bytes != sizeof(lfweb_indexed_video) ||
      result.audio_encoding != LF_AUDIO_S16_NATIVE ||
      result.audio_layout != LF_AUDIO_INTERLEAVED ||
      result.audio_rate_numerator != 48000U ||
      result.audio_rate_denominator != 1U || result.audio_channels != 1U ||
      result.audio_produced_samples == 0U ||
      result.audio_produced_samples > LFWEB_AUDIO_CAPACITY) {
    return -3;
  }
  for (size_t i = 0U; i < (size_t)LFWEB_VIDEO_WIDTH * LFWEB_VIDEO_HEIGHT; ++i) {
    const uint32_t color = lfweb_warm_ntsc_palette[lfweb_indexed_video[i]];
    const size_t offset = i * 4U;
    lfweb_rgba_video[offset] = (uint8_t)(color >> 16U);
    lfweb_rgba_video[offset + 1U] = (uint8_t)(color >> 8U);
    lfweb_rgba_video[offset + 2U] = (uint8_t)color;
    lfweb_rgba_video[offset + 3U] = UINT8_C(0xFF);
  }
  lfweb_audio_samples = result.audio_produced_samples;
  return (int)lfweb_audio_samples;
}

EMSCRIPTEN_KEEPALIVE uintptr_t lfweb_player_video_buffer(void) {
  return (uintptr_t)lfweb_rgba_video;
}

EMSCRIPTEN_KEEPALIVE uintptr_t lfweb_player_audio_buffer(void) {
  return (uintptr_t)lfweb_audio;
}

EMSCRIPTEN_KEEPALIVE int lfweb_player_destroy(void) {
  return lfweb_destroy_instance();
}

int main(void) { return 0; }
