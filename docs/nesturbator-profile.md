# Real profile: `nesturbator-ntsc-v1`

This document describes libfuturo's experimental adapter around the exact
public Nesturbator source commit `2338608ab184f040620a30d17756f5e06a42d4e3`.
The selected library is linked into the host process. Error results do not
contain a faulty native core, and this integration makes no crash-isolation
claim.

## Identity and effective configuration

| Field | Value |
|---|---|
| Profile / core | `nesturbator-ntsc-v1` / `nesturbator` |
| Nesturbator source | `2338608ab184f040620a30d17756f5e06a42d4e3` |
| API / behavior revision | `1` / `9` |
| Effective configuration | `nesturbator-default` |
| Maximum content extent | 67,108,864 bytes (64 MiB) |

The pinned core exposes no machine-option fields. A NULL configuration ID
selects `nesturbator-default`; that exact ID is also accepted explicitly.
Other well-formed configuration IDs return `LF_UNSUPPORTED` before the core
loader is called. The adapter does not invent configuration controls the core
does not expose.

## Content loading and replacement

The caller supplies an in-memory content span and a complete
`lf_load_request`. The pointer must refer to at least `content_size_bytes`
readable bytes for the whole call. A non-NULL configuration string must be
readable and NUL-terminated for the whole call. The adapter enforces the
64 MiB profile limit before calling the parser. Zero-byte content, missing
required pointers, and malformed extensible records are invalid requests.

Nesturbator is the cartridge validator. The adapter does not duplicate its
iNES/NES 2 parser or classify mapper details independently. The pinned core
refuses malformed, truncated, extra-payload, unsupported-board, or
out-of-profile cartridges with `NESTURBATOR_ERR_CARTRIDGE`; libfuturo reports
that refused-content category as `LF_INVALID_ARGUMENT`. Exact-limit content
passes the adapter's extent gate, then remains subject to core validation.

| Result | Active session and result postcondition |
|---|---|
| `LF_OK` | The core has copied the accepted content. `loaded=1`, content extent and effective configuration describe the new cartridge. The adapter resets pending input, frame/tick history, and a prior halted state only after the core reports successful load. |
| `LF_INVALID_ARGUMENT` | Invalid records, required pointers, empty content, or core-refused content are reported. A valid result record still describes the prior active session; if no content was active, it reports `loaded=0`, zero extent and NULL configuration. |
| `LF_UNSUPPORTED` | A well-formed request names an unavailable configuration. The prior loaded state and metadata remain active. |
| `LF_LIMIT_EXCEEDED` | Content above 64 MiB is rejected before parser reads or core allocation. The prior session remains active. |
| `LF_RESOURCE_EXHAUSTED` | A forwarded allocator refusal during candidate cartridge allocation is returned. The pinned loader allocates and copies the candidate before replacing the active cartridge; the prior session remains active. |

For load failures, the consumer test checks the active metadata, caller content
bytes, pending input and next frame against an untouched instance with the same
successful input/frame history. It injects failure at each allocation position
observed during a valid generated NROM load through the caller's allocator,
including the core's forwarded cartridge allocation. This establishes the
selected transaction cases for this pin; it does not classify every possible
parser input or imply that arbitrary native pointers can be validated.

## Ownership and native call preconditions

| Object | Owner and lifetime |
|---|---|
| `lf_instance` | The host owns the opaque handle returned by `lf_create` and must serialize operations, including destroy. |
| Content bytes | The host owns its input bytes. Nesturbator copies accepted cartridge data during load; it does not retain the caller's span. |
| Configuration ID | Borrowed from the host only for the load call; NULL selects the effective default. |
| Custom allocator and context | Both callbacks must be provided together, return malloc-aligned storage, and remain usable until instance destruction. The context is borrowed. |
| Load result configuration string | Immutable adapter-owned storage, valid while the linked library remains live. |

As with any C API, a non-NULL pointer must be valid, suitably aligned, and
readable or writable for the declared span. `struct_size` is checked before
extension fields are inspected. These are caller preconditions; the native
adapter is not a memory-safety boundary.

## Evidence limits

The local consumer runs generated original cartridge data through public
libfuturo calls against the exact pin. The fixture source and its reproducible
identity recipe are recorded in [the adapter seam notes](nesturbator-seams.md).
This profile does not establish persistent-save durability, machine snapshots,
an installed or relocated package, hardware accuracy, browser behavior, or
another host/target row.
