# libfuturo shared native contract

This document defines the shared rules for the experimental libfuturo C
source API. It covers the host/core boundary, not a stable binary ABI or a
security boundary. Profile documents remain authoritative for supported
values, limits, timing details, and core-specific results:
[synthetic-v1](synthetic-profile.md) and
[nesturbator-ntsc-v1](nesturbator-profile.md), and
[muhtari-ntsc-v1](muhtari-profile.md).

## Requirement words

The uppercase words **MUST**, **MUST NOT**, **SHOULD**, **SHOULD NOT**, and
**MAY** have the meanings defined by [RFC 2119](https://www.rfc-editor.org/rfc/rfc2119.html),
as clarified by [RFC 8174](https://www.rfc-editor.org/rfc/rfc8174.html).
Only these words in uppercase carry those special meanings in this document.

- **MUST** is an absolute requirement; **MUST NOT** is an absolute
  prohibition.
- **SHOULD** and **SHOULD NOT** express recommendations. A conforming
  implementation may depart only for a valid reason after the implications
  are understood and weighed.
- **MAY** marks a genuinely optional behavior.

## Shared obligations

<a id="lc-life-01"></a>
### LC-LIFE-01 — instance lifecycle

The host MUST own the `lf_instance` handle returned by `lf_create`. The host
MUST serialize operations on an instance, including `lf_destroy`. A successful
destroy consumes the supplied owner handle and clears it; a null owner handle
may be destroyed as specified by the API. If creation fails, no instance
handle is transferred to the host. These rules do not make stale aliases valid
and do not promise concurrent calls.

<a id="lc-own-01"></a>
### LC-OWN-01 — memory ownership and lifetime

Pointers supplied by the host MUST refer to valid, suitably aligned memory for
the declared extent and for the duration required by the call. A successful
load MUST leave the host free to release or change its input bytes after the
call. Audio and video destinations and copied media bytes remain host-owned;
the library MUST NOT retain those output pointers. Library-owned identity
strings remain valid only for the lifetime stated by the applicable profile
and linked library.

The host MUST keep declared audio and video destination spans disjoint from
each other, request/result records, and instance storage. For `lf_copy_media`,
the full declared destination capacity span MUST be disjoint from its
`lf_media_info` output record and instance storage. Adjacent spans in one
allocation are permitted. Overlap is invalid caller use; the library does not
promise runtime detection or valid outputs for such a call.

<a id="lc-load-01"></a>
### LC-LOAD-01 — load state changes

A successful load replaces the active content and begins the profile-defined
session state. A rejected load MUST NOT replace the active session. When a
valid result record is available, its failure contents and the precise status
mapping are defined by the selected profile. A rejected request against an
unloaded instance MUST leave it unloaded. This obligation covers the state
transition; it does not require profiles to accept the same content or expose
the same configuration options.

<a id="lc-input-01"></a>
### LC-INPUT-01 — logical input

The host supplies logical button state through `lf_set_input`. A successful
call updates pending input; the selected profile defines its accepted mask and
sampling point. Device discovery and physical-controller mapping remain host
responsibilities. A host MUST NOT infer that changing pending input advances
guest time.

<a id="lc-time-01"></a>
### LC-TIME-01 — guest progress

`lf_run_request.work_units` is measured in the selected profile's guest-work
unit. `lf_run_result.actual_units` and `cumulative_units` report completed
work in that same unit. They MUST NOT be presented as host elapsed time. If a
profile reports a finer source clock, that clock and its cumulative value are
separate measurements with independent validity; an implementation MUST NOT
derive one from the other unless the profile explicitly defines that
relationship.

<a id="lc-limit-01"></a>
### LC-LIMIT-01 — bounds and preflight rejection

Each profile MUST expose or document its applicable work, media, and output
bounds. A host MUST check the selected profile rather than assume one profile's
limits apply to another. Requests rejected during preflight, including work
limit and output-capacity failures, MUST NOT advance guest work or modify
caller output buffers. Each profile defines the exact bound and status.

<a id="lc-error-01"></a>
### LC-ERROR-01 — status meaning and postconditions

`LF_INVALID_ARGUMENT` identifies a malformed or invalid request;
`LF_UNSUPPORTED` identifies a well-formed operation or value the selected
profile does not support; `LF_LIMIT_EXCEEDED` identifies a profile bound;
`LF_BUFFER_TOO_SMALL` identifies insufficient caller output capacity; and
`LF_RESOURCE_EXHAUSTED` identifies a resource allocation failure. A profile
MUST define the postcondition for each result it can return. Callers MUST use
the operation's documented postcondition rather than infer rollback from the
status name alone.

<a id="lc-host-01"></a>
### LC-HOST-01 — persistent media and durable writes

`lf_copy_media` exposes a host-owned copy of the profile's current persistent
media span. The media identity names the media kind or slot; the host associates
the bytes with content and configuration identity. A guest-write generation
is core state information, not a host revision or durability receipt. Media
import changes in-memory core state under the profile's rules; it is not a
durable commit. The host owns save serialization, file or device writes,
recovery, and any durable acknowledgment. Core support for media access does
not imply file I/O, crash safety, or cross-profile save compatibility.

## Traceability index

The examples illustrate normal public use. The cited conformance and
integration assertions establish the listed behavior for their stated
profiles; they do not broaden the support matrix.

| Obligation | Public declarations | Example | Profile rule | Executable assertion |
|---|---|---|---|---|
| [LC-LIFE-01](#lc-life-01) | `lf_create`, `lf_destroy` in [`libfuturo.h`](../include/libfuturo/libfuturo.h) | [`main`](../examples/synthetic/main.c) creates and destroys its owner. | [Synthetic ownership](synthetic-profile.md#ownership-errors-and-postconditions); [Nesturbator ownership](nesturbator-profile.md#ownership-and-native-call-preconditions) | [`test_allocator_lifecycle`](../tests/synthetic_boundaries.c) and the `nesturbator_probe` CTest. |
| [LC-OWN-01](#lc-own-01) | `lf_load`, `lf_advance`, `lf_copy_media`, `lf_import_media` | [`main`](../examples/synthetic/main.c) retains host-owned output copies. | [Synthetic ownership](synthetic-profile.md#ownership-errors-and-postconditions); [Nesturbator ownership](nesturbator-profile.md#ownership-and-native-call-preconditions); [Muhtari ownership](muhtari-profile.md#ownership-and-call-preconditions) | `synthetic_session`, `nesturbator_session` and the relocated `muhtari_installed_consumer` buffer-lifetime assertions. |
| [LC-LOAD-01](#lc-load-01) | `lf_load`, `lf_load_request`, `lf_load_result` | [`main`](../examples/synthetic/main.c) demonstrates the successful load path. | [Synthetic load effects](synthetic-profile.md#in-memory-media); [Nesturbator replacement](nesturbator-profile.md#content-loading-and-replacement) | [`check_load_state`](../tests/conformance.c) with the [`ExpectConformanceFailure` harness](../cmake/ExpectConformanceFailure.cmake), plus `test_capability_and_synthetic_load_boundaries` and `exercise_load_failure_cases`. |
| [LC-INPUT-01](#lc-input-01) | `lf_input`, `lf_set_input` | [`main`](../examples/synthetic/main.c) supplies a sequence of logical masks. | [Synthetic sampling](synthetic-profile.md#input-and-state-transitions); [Nesturbator sampling](nesturbator-profile.md#input-frames-video-and-audio); [Muhtari sampling](muhtari-profile.md#input-frames-video-and-audio) | `synthetic_session`, `nesturbator_session` and the relocated `muhtari_installed_consumer` input/result assertions. |
| [LC-TIME-01](#lc-time-01) | `lf_run_request`, `lf_run_result`, `lf_time_unit` | [`main`](../examples/synthetic/main.c) checks requested and cumulative guest units. | [Synthetic time](synthetic-profile.md#input-and-state-transitions); [Nesturbator time](nesturbator-profile.md#input-frames-video-and-audio); [Muhtari time](muhtari-profile.md#input-frames-video-and-audio) | [`check_guest_units`](../tests/conformance.c) with the [`ExpectConformanceFailure` harness](../cmake/ExpectConformanceFailure.cmake), plus synthetic, Nesturbator and relocated Muhtari progression assertions. |
| [LC-LIMIT-01](#lc-limit-01) | `lf_profile`, `lf_run_request`, `lf_run_result` | [`main`](../examples/synthetic/main.c) reads the selected profile limits. | [Synthetic bounds](synthetic-profile.md#identity-capabilities-and-limits); [Nesturbator bounds](nesturbator-profile.md#input-frames-video-and-audio) | [`test_work_and_lifetime_boundaries`](../tests/synthetic_boundaries.c) and `exercise_frame_failures`. |
| [LC-ERROR-01](#lc-error-01) | `lf_status` and all status-returning declarations | [`main`](../examples/synthetic/main.c) reports status results. | [Synthetic postconditions](synthetic-profile.md#ownership-errors-and-postconditions); [Nesturbator postconditions](nesturbator-profile.md#errors-and-postconditions) | `synthetic_boundaries`, `exercise_load_failure_cases`, and `exercise_frame_failures`. |
| [LC-HOST-01](#lc-host-01) | `lf_media_info`, `lf_copy_media`, `lf_import_media` | [`main`](../examples/synthetic/main.c) copies media into host storage. | [Synthetic media](synthetic-profile.md#in-memory-media); [Nesturbator media](nesturbator-profile.md#persistent-media-and-extent) | [`ExpectNesturbatorSaveRestart.cmake`](../cmake/ExpectNesturbatorSaveRestart.cmake) checks commit, fresh restore, and prior-save recovery. |

## Reading the profile rules

The traceability index points to profile-owned details rather than restating
them. Profile tables define exact input bits, work units, buffer geometry,
content limits, capability support, status mapping, and result postconditions.
The shared baseline does not promise a stable source API, binary ABI,
cross-compiler layout, sandbox, browser runtime, or behavior beyond the
profiles and evidence linked here.
