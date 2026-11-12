# Phase 6: Multi-Profile Browser Consumer - Discussion Log

> **Audit trail only.** Decisions are captured in `06-CONTEXT.md`; this log preserves alternatives considered and auto-resolved recommendations.

**Date:** 2026-11-11  
**Phase:** 6-Multi-Profile Browser Consumer  
**Areas discussed:** package/profile set, selector and session reset, rendering/timing/audio, PAL save boundary, PAL color mapping and licensing, save compatibility, verification/CI

---

## Package and profile contract

| Option | Description | Selected |
|--------|-------------|----------|
| One profile-set package | Bind the ordered NTSC/PAL pair set in one v0.12.0 package and one consumer. | ✓ |
| Separate profile packages | Duplicate builds and browser consumers by region. | |
| Infer region from content | Select a region from file name or ROM bytes. | |

**Auto-selected choice:** One profile-set package, as recommended by the existing milestone context and package/API advisor.

## Selector and session reset

| Option | Description | Selected |
|--------|-------------|----------|
| Native NTSC-default selector | Validate before read/advance and reset all guest-owned/browser session state on a stopped profile change. | ✓ |
| Infer selection or switch mid-run | Guess region or retain state while changing active profile. | |

**Auto-selected choice:** Native NTSC-default selector and full reset; matches product boundary, accessibility guidance, and existing host lifecycle patterns.

## Rendering, timing, audio, and input

| Option | Description | Selected |
|--------|-------------|----------|
| Profile-driven metadata with bounded max buffers | Use fixed maximum buffers for the two allowlisted profiles; enforce active limits, rational cadence, and input masks. | ✓ |
| NTSC constants for both | Reuse existing dimensions, frame cadence, buffers, and all keys. | |
| Dynamic buffers | Allocate and replace all buffers each profile transition. | |

**Auto-selected choice:** Profile-driven metadata with fixed maximum buffers; avoids new allocation lifetime complexity while honoring PAL extents and masks.

## PAL save and media boundary

| Option | Description | Selected |
|--------|-------------|----------|
| Disable save UI and bypass every media/IndexedDB path | Preserve NTSC persistence and reject unsupported PAL media. | ✓ |
| Attempt persistence and report a later error | Copy media or access IndexedDB before discovering PAL is unsupported. | |

**Auto-selected choice:** Enforce capability before identity construction, lookup, media copy, or database open; duplicate the guard in C.

## PAL pixel colors and licensing

| Option | Description | Selected |
|--------|-------------|----------|
| Use the release-bound PAL table with attribution and pixel oracle | Copy only the required table; retain the upstream MIT/BSD-3-Clause provenance and validate rendered colors. | ✓ |
| Reuse NTSC palette | Apply existing NTSC RGB mapping to PAL indexed pixels. | |
| Add a palette dependency | Introduce a runtime/test package for one static palette. | |

**Auto-selected choice:** Use the exact released warm PAL table. Code inspection showed a separate PAL table in Muhtari v0.12.0, while LibFuturo's public video contract provides INDEX8 only. Copying the small table with notice is flatter and supports correct pixels without a dependency.

## Save compatibility and CI

| Option | Description | Selected |
|--------|-------------|----------|
| Preserve old rows and keep existing explicit user choices | Refuse exact-build mismatch, offer no-save or explicit deletion, then keep the v0.12.0 NTSC save/reload proof. | ✓ |
| Automatically migrate or replace old rows | Rewrite stored state without explicit user choice. | |

**Auto-selected choice:** Preserve user data and keep the existing one-job canonical browser route; no new CI machinery is justified by the available timing evidence.

---

## Advisor synthesis

Three Phase 6 advisors reviewed UI/state, package/FFI, and browser timing/rendering. Their recommendations were synthesized with the milestone's existing product, security/privacy, licensing, and CI constraints. The exact PAL table and licensing notice were then confirmed directly against released Muhtari v0.12.0 source and notices, read-only.

## the agent's Discretion

- Choose the smallest existing implementation and test seams that prove each decision.
- Keep NTSC palette/output/save behavior as a regression.
- Use local container/browser feedback; leave hosted evidence pending until exact source/ref/workflow binding exists.

## Deferred Ideas

- PAL battery saves and machine snapshots; other browsers/targets; hardware calibration; additional profiles; and unmeasured CI infrastructure.
