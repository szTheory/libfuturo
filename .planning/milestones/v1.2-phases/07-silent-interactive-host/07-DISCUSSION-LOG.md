# Phase 7: Silent Interactive Host - Discussion Log

> **Audit trail only.** Do not use as input to planning, research, or execution agents.
> Decisions are captured in 07-CONTEXT.md; this log preserves the alternatives considered.

**Date:** 2026-11-02
**Phase:** 7-Silent Interactive Host
**Areas discussed:** Content opening and error handling, Keyboard mapping and focus, Video palette and scaling

---

The maintainer selected all three areas and asked for cross-role, primary-source research followed by a coherent recommendation package to apply. A first three-agent review was followed by an adversarial cross-cutting pass; the exact pinned palette source and its license/provenance were verified directly. The maintainer's stated preference is a small dependency surface and, when practical, a small host-owned copy over adding a dependency.

## Content opening and error handling

| Option | Description | Selected |
|--------|-------------|----------|
| AppKit Open panel plus optional --content path through one bounded loader | Familiar interactive file selection; automation uses the same host path; no separate fixture behavior. Includes controlled error reporting and teardown. | ✓ |
| Finder document-open and drag-and-drop | Convenient handoff but adds document registration/drop-target and focus/accessibility cases beyond the smallest host. | |
| Command-line path only | Smallest route and close to the existing C example, but offers less direct native dogfooding and weaker visible error feedback. | |

**User's choice:** Follow the synthesized recommendation.
**Notes:** Bound reads by the profile maximum, reject non-regular/empty/invalid content, avoid logging user paths or bytes, and perform the same ordered cleanup for load failures as close. The picker is not a sandbox.

---

## Keyboard mapping and focus

| Option | Description | Selected |
|--------|-------------|----------|
| Port 0 arrows + Space; port 1 W/A/S/D + F | Fixed, visible two-port mapping with no overlap between clusters. | ✓ |
| Reverse the two key clusters | Also covers the profile, but assigns the primary port to the less conventional cluster for a one-player title. | |
| Configurable remapping | More flexible, but adds settings/state/UI outside this one-profile dogfood host. | |

**User's choice:** Follow the synthesized recommendation.
**Notes:** Track key-down/up in the responder chain and clear held input when the game view, window, or app loses focus. Use no global monitor. Input remains sampled at the profile's advance-start point; finer-time input is not promised.

---

## Video palette and scaling

| Option | Description | Selected |
|--------|-------------|----------|
| Copy the exact pinned Muhtari warm NTSC palette with MIT/BSD-3-Clause notices | Matches the pinned core's own host palette without linking a new dependency; requires exact provenance, notices, and explicit RGB byte-order checks. Colors remain an emulator approximation. | ✓ |
| Author a new MARIA-convention palette | Avoids copying a third-party table but duplicates work for this exact core pin and still requires host-selected RGB values. | |
| Grayscale diagnostic mapping | Simplest to explain and test, but a poor fit for trying a title because chroma is lost. | |

**User's choice:** Follow the synthesized recommendation.
**Notes:** Keep raw INDEX8 output unchanged and test it separately from mapped RGB. Preserve the 320:242 raster ratio, letterbox, and use nearest-neighbor scaling. Do not claim calibrated hardware colors or a 4:3 pixel aspect. The upstream palette test is not a complete independent NTSC oracle.

---

## the agent's Discretion

- Use a private serial guest queue, absolute monotonic rational deadlines, one frame at most per call, and no catch-up bursts; under sustained overload guest time may lag wall time. Timer delivery is not real-time.
- Make stop/call ordering linearizable and destroy/free only after in-flight work returns. Coalesce immutable frame snapshots for the UI. Allocate the required 801-sample silent PCM output buffer and discard samples.
- Keep AppKit/Objective-C and system-framework linkage on the host only. Prefer a separate installed consumer if that keeps the SDK's C target boundary unchanged; bundle as a .app only if a local launch smoke check requires it.
- Choose an AppKit view/Core Graphics implementation based on race-free ownership, crisp scaling, and a deterministic presentation oracle.

## Deferred Ideas

No new user-suggested capability was added. Drag-and-drop/document registration, configurable key maps, palette settings, hardware-calibrated 4:3/CRT presentation, full player UX, other profiles/platforms, and crash isolation remain outside this phase. Phase 8 owns audio output.
