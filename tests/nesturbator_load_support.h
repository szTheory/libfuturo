#ifndef LIBFUTURO_TESTS_NESTURBATOR_LOAD_SUPPORT_H
#define LIBFUTURO_TESTS_NESTURBATOR_LOAD_SUPPORT_H

#include <stddef.h>
#include <stdint.h>
#include <stdlib.h>

#define LF_LOAD_CORPUS_MAX_LIVE_ENTRIES 128U
#define LF_LOAD_CORPUS_MAX_LIVE_BYTES ((size_t)96U * 1024U * 1024U)
#define LF_LOAD_CORPUS_MAX_SINGLE_ALLOCATION ((size_t)8U * 1024U * 1024U)

typedef struct load_allocation_tracker {
  void *live_allocations[LF_LOAD_CORPUS_MAX_LIVE_ENTRIES];
  size_t live_sizes[LF_LOAD_CORPUS_MAX_LIVE_ENTRIES];
  size_t live;
  size_t live_bytes;
  size_t allocations;
  size_t frees;
  size_t calls;
  size_t invalid_frees;
  uint32_t bound_exceeded;
} load_allocation_tracker;

static void *load_tracked_allocate(void *context, size_t bytes) {
  load_allocation_tracker *tracker = context;
  void *allocation = NULL;
  size_t index = 0U;

  if (tracker == NULL || bytes > LF_LOAD_CORPUS_MAX_SINGLE_ALLOCATION ||
      bytes > LF_LOAD_CORPUS_MAX_LIVE_BYTES ||
      tracker->live_bytes > LF_LOAD_CORPUS_MAX_LIVE_BYTES - bytes) {
    if (tracker != NULL) {
      tracker->bound_exceeded = 1U;
    }
    return NULL;
  }
  tracker->calls += 1U;
  allocation = malloc(bytes);
  if (allocation == NULL) {
    return NULL;
  }
  for (index = 0U; index < LF_LOAD_CORPUS_MAX_LIVE_ENTRIES; ++index) {
    if (tracker->live_allocations[index] == NULL) {
      tracker->live_allocations[index] = allocation;
      tracker->live_sizes[index] = bytes;
      tracker->live += 1U;
      tracker->live_bytes += bytes;
      tracker->allocations += 1U;
      return allocation;
    }
  }
  tracker->bound_exceeded = 1U;
  free(allocation);
  return NULL;
}

static void load_tracked_deallocate(void *context, void *allocation) {
  load_allocation_tracker *tracker = context;
  size_t index = 0U;

  if (allocation == NULL) {
    return;
  }
  if (tracker == NULL) {
    free(allocation);
    return;
  }
  for (index = 0U; index < LF_LOAD_CORPUS_MAX_LIVE_ENTRIES; ++index) {
    if (tracker->live_allocations[index] == allocation) {
      tracker->live_allocations[index] = NULL;
      tracker->live_bytes -= tracker->live_sizes[index];
      tracker->live_sizes[index] = 0U;
      tracker->live -= 1U;
      tracker->frees += 1U;
      free(allocation);
      return;
    }
  }
  tracker->invalid_frees += 1U;
}

static int load_tracker_balanced(const load_allocation_tracker *tracker) {
  return tracker != NULL && tracker->live == 0U &&
         tracker->live_bytes == 0U &&
         tracker->allocations == tracker->frees &&
         tracker->invalid_frees == 0U && tracker->bound_exceeded == 0U;
}

static int load_tracker_same_live_set(const load_allocation_tracker *before,
                                      const load_allocation_tracker *after) {
  size_t index = 0U;
  size_t other = 0U;

  if (before == NULL || after == NULL || before->live != after->live ||
      before->live_bytes != after->live_bytes) {
    return 0;
  }
  for (index = 0U; index < LF_LOAD_CORPUS_MAX_LIVE_ENTRIES; ++index) {
    if (before->live_allocations[index] == NULL) {
      continue;
    }
    for (other = 0U; other < LF_LOAD_CORPUS_MAX_LIVE_ENTRIES; ++other) {
      if (before->live_allocations[index] == after->live_allocations[other] &&
          before->live_sizes[index] == after->live_sizes[other]) {
        break;
      }
    }
    if (other == LF_LOAD_CORPUS_MAX_LIVE_ENTRIES) {
      return 0;
    }
  }
  return 1;
}

#endif
