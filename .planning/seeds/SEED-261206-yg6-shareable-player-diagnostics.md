---
id: SEED-261206-yg6
status: dormant
planted: 2026-12-06
planted_during: v1.3 — Linux Profile-Aware Reference Host, milestone closeout
trigger_when: when selecting a player dogfooding milestone or designing user-facing support for player errors and crashes
scope: unknown; likely a staged player diagnostics and shareable support-report capability
provenance: Maintainer direction during LibFuturo player dogfooding on 2026-12-06; captured as future work, not a current milestone change
audit_acknowledged:
  milestone: v1.6
  at: 2026-12-10
  status: dormant
---

# SEED-261206-yg6: Shareable, AI-ready player diagnostics and crash reports

## Idea

Design player diagnostics that make it easy for users to give maintainers useful evidence when content fails to open, playback fails, or the player crashes. Provide an easy, user-controlled way to review and share a concise human-readable report plus structured, machine-readable context that can also be supplied to an AI assistant. Capture the failure stage, useful error chain, player and core/profile/configuration identities, relevant host/build details, and bounded session context. Treat in-app failures and process crashes as separate evidence paths where needed.

Use context-rich structured events (the “wide event” approach) as one design input, inspired by [Logging Sucks](https://loggingsucks.com/). Choose fields and implementation based on actual player failure workflows, not by copying a logging recipe wholesale.

## Why This Matters

The current macOS player reduces a failed content open to a generic dialog, so a user cannot easily send the reason the attempt failed. Useful, privacy-conscious diagnostics would help maintainers fix issues for this user and for other LibFuturo users, and would give human or AI-assisted debugging the context needed to distinguish profile rejection, file reading, core creation, and later playback failures.

Reports should be useful without exposing game data or private machine details. Keep sharing user-controlled, reviewable, and off by default for automatic uploads. Do not include ROM/save bytes, credentials, or raw local file paths by default; define redaction and consent before adding any upload service.

## When to Surface

**Trigger:** when selecting a player dogfooding milestone or designing user-facing support for player errors and crashes.

Start from the supported player surfaces and real error flows. Decide how ordinary failures and process crashes are captured, correlated, reviewed, and exported before choosing a logging backend or upload mechanism.

## Scope Estimate

**Unknown.** A local structured event trail and “copy diagnostics” action may be a focused first slice. Crash-report collection, cross-platform parity, retention controls, redaction, and any opt-in upload path add separate design and security work.

## Questions for Planning

- What is the smallest useful report for a content-open failure, core error, audio/video startup failure, or process crash?
- Which stable event fields let maintainers reconstruct stage and cause without logging content bytes or sensitive paths?
- How should player, SDK, core, profile, configuration, build, and host identities be represented and versioned?
- Should the first share surface copy a redacted text summary, export a structured file, or both? How does the user inspect it before sending?
- How can a crash that terminates the process be connected to the last safe in-app events without pretending an in-app logger can capture the crash itself?
- What is the local retention policy? Is any later upload explicitly opt-in, and what exact data does it send?
- How can a report be concise and understandable to a user while retaining enough structured context for maintainers and AI-assisted diagnosis?

## Related Seeds

- [Game-development introspection tools](SEED-261203-268-game-development-introspection-tools.md) concerns system-specific views into emulated machine state; this seed concerns diagnosing and sharing player failures.
- [Agent control of a running player](SEED-261203-ddq-agent-control-of-running-player.md) may eventually automate collection, but does not define the report's fields or sharing/privacy contract.
- [Screenshot and video capture](SEED-261203-lqx-player-screenshot-video-capture.md) may provide visual evidence, but does not replace structured failure context.

## Breadcrumbs

- [`LFHostApplication.m`](../../src/macos-host/LFHostApplication.m) currently maps content-open failures to a generic “Could not open content” alert, which hides the useful underlying error from the user.
- [`LFHostSession.m`](../../src/macos-host/LFHostSession.m) has stage-specific errors internally and enforces the selected profile's content limit before creating the core; this is a useful source for designing actionable failure reports.
- [`gabbaboy-profile.md`](../../docs/gabbaboy-profile.md) records that the DMG profile accepts only 32 KiB ROMs for its supported ROM-only, MBC1, and MBC5 topologies. A retail Pokémon Red image is likely rejected at this boundary before GabbaBoy runs.
- [`native-macos-host.md`](../../docs/native-macos-host.md) describes current macOS player behavior and boundaries; it can anchor a first host-specific diagnostics slice.
- [Existing game-development introspection seed](SEED-261203-268-game-development-introspection-tools.md) and [live-player control seed](SEED-261203-ddq-agent-control-of-running-player.md) are related future ideas with different goals.

## New dogfooding evidence — 2026-12-07

The maintainer reported input feeling laggy and the display jumping while playing RC Pro-Am 2 in the local Experimental NES route; local CPU pressure may also be present. The installed player executable matches the exact candidate already qualified against Nesturbator v0.1.20. That qualification used generated NROM content, so it does not cover this retail title. The player currently has no useful structured per-session input/presentation timing report or user-shareable diagnostic; the app was closed during this inspection. This makes privacy-safe playback telemetry and a short support-report export more valuable for the next dogfooding milestone, but does not select that milestone by itself.

## Provenance

Captured from the maintainer's 2026-12-06 follow-up: diagnostics should help the maintainer and other users send back enough signal to fix bugs, including crash reports, and should provide useful context for AI-assisted debugging. The maintainer asked that this be remembered as future work rather than triggering an immediate logging redesign.
