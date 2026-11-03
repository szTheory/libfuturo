---
status: resolved
trigger: "Diagnose UAT gap G-07-1 in Phase 07: automated evidence does not prove the relocated installed macOS host's production LFHostView presents generated diagnostic pixels and raster geometry correctly."
created: 2026-11-03T00:00:00-04:00
updated: 2026-11-03T21:00:03Z
---

## Current Focus

hypothesis: No current relocated-host route both produces a known nonblack diagnostic frame and asserts production-view output: `host_display` sets port-0 fire but captures a synthetic layer; app smoke defaults input to released and only counts presentation callbacks.
test: Inspect the production input-state default, initial session mask, smoke argument parser, and first-frame fixture oracle.
expecting: Confirm app smoke's generated frame can be black under its default mask and that it lacks a test-only input selector as well as pixel capture.
next_action: None. Phase 7 Plan 07-07 added and verified the production-view pixel and geometry evidence.
bug_class: bohrbug (deterministic acceptance-evidence gap)

reasoning_checkpoint:
  hypothesis: "No registered relocated-host path presents a known nonblack diagnostic image through production `LFHostView` and then checks its pixels/geometry: host_display's pixel oracle is isolated from the view, and native smoke uses default input with callback-only assertions."
  confirming_evidence:
    - "`host_display` CMake sources omit `main.m`; `LFDisplayTests.m:92-119,122-168` constructs a fresh CALayer tree and captures it with `renderInContext:`."
    - "`LFHostView` is only declared/implemented in `main.m`; the production smoke marker at `run-native-smoke.sh:56` is native-window/presentation/close/result and checks child exit, not pixels."
    - "`LFInputState` initializes `_buttons` to zero; native app passes that released mask into the session before open, while `LFDisplayTests.m` explicitly sets port-0 fire before producing its literal nonblack startup image."
    - "UAT test 25 and VERIFICATION truth 3 explicitly say no pixels are captured from the production view."
  falsification_test: "Finding an existing registered relocated-host assertion that supplies a known diagnostic input, reads production LFHostView/window pixel bytes, and checks expected raster geometry would disprove the diagnosis; source and result contracts contain no such assertion."
  fix_rationale: "A deterministic test-only input and in-process capture/assertion at the production view's completed presentation boundary would test actual host wiring while keeping the existing installed-host and generated-fixture path. No public SDK API is needed."
  blind_spots: "No canonical or focused tests were run by scope. Static inspection does not prove the live view is currently correct or that a chosen AppKit/Core Animation capture primitive will be stable across all backing scales."
  candidate_causes:
    - "code: `LFHostView` is private to main.m and has no test-facing pixel/geometry readback seam."
    - "config: the host_display target excludes main.m, and the relocated native smoke result schema accepts presentation callbacks without pixel evidence or deterministic diagnostic input."
  and_gate: "yes: production pixel evidence needs both a deterministic nonblack diagnostic input and capture/assertion from the real view. The existing display route has deterministic input but no production view; app smoke has the real view but released input and no pixel/geometry readback."

## Symptoms

expected: The relocated installed host's production `LFHostView` presents the generated diagnostic frame with literal expected RGB pixels and raster geometry, verified through the real host view wiring.
actual: Existing pixel assertions exercise a separately created test layer. Native host smoke confirms frame delivery and presentation callbacks but does not capture or inspect pixels from `LFHostView`.
errors: None; this is an acceptance-evidence gap, not a reported runtime failure.
reproduction: UAT test 25 in `.planning/phases/07-silent-interactive-host/07-UAT.md`.
started: Discovered during Phase 07 verification on 2026-11-03 after the canonical `./scripts/check.sh` run and UI audit.

## Eliminated

## Evidence

- timestamp: 2026-11-03T10:09:22Z
  checked: `.planning/debug/knowledge-base.md`
  found: No debug knowledge base exists.
  implication: No prior resolved pattern can prioritize this diagnosis; continue with direct source and acceptance-artifact inspection.

- timestamp: 2026-11-03T10:10:42Z
  checked: `.planning/STATE.md` and `.planning/phases/07-silent-interactive-host/07-UAT.md` (plus `START-HERE.md` and `.planning/WORKFLOW.md`)
  found: State is on Phase 7, 07-05 complete and 07-06 remaining; its blocker summary claims display-pixel evidence exists. UAT test 25 is a major issue and G-07-1 has no root cause/artifacts recorded: specific test expects relocated production `LFHostView` pixel and raster evidence, while existing pixel assertions use a separately created test layer and native smoke only sees frame-delivery/presentation callbacks. UAT 13/14/17 separately pass their narrower palette/raw-pixel/geometry checks.
  implication: The failure is a deterministic coverage boundary mismatch rather than a reported rendering failure; documentation/state may have merged evidence from a test layer with production-view qualification. Source inspection is needed to verify the missing seam and define a valid oracle.

- timestamp: 2026-11-03T10:10:42Z
  checked: `tests/installed-macos-host/LFDisplayTests.m`, `main.m`, `CMakeLists.txt`, and `run-native-smoke.sh`
  found: `host_display` uses `make_display_layer` to construct a fresh root/video `CALayer`, sets it up with the same adapter and nearest-filter properties, then captures that synthetic tree with `renderInContext:`. The target links `LFDisplayTests.m`, `LFHostSession.m`, and `LFDisplayAdapter.m`, but omits `main.m`, where the private `LFHostView` class is implemented. It does pass a real fixture frame through `LFHostSession` and checks literal startup RGBA before drawing it into the test-created layer; other broad RGB tests use generated indices. Production `LFHostView` is created by the app, sets the image on its private `_videoLayer`, and increments `completedPresentations` after transaction completion only after visibility/contents/generation guards; no view pixel capture/result field is present. The smoke launches the relocated app and demands `native-window=pass presentation=pass close=pass result=pass` plus child exit, but does not inspect pixels or report raster geometry.
  implication: The adapter, diagnostic frame, and a separately reconstructed Core Animation tree are covered, and the live host view's callbacks are covered, but no assertion observes the composed pixel output of the live production view. The missing seam is a narrow test-only/in-process capture/assertion from `LFHostView` (or its actual layer tree) during the relocated smoke path; a public SDK API is not indicated by the acceptance gap.

- timestamp: 2026-11-03T10:10:42Z
  checked: `.planning/phases/07-silent-interactive-host/07-VERIFICATION.md` truths 3 and HOST-03, plus `07-UI-REVIEW.md` visual finding
  found: The verifier explicitly marks production-view pixels uncertain and describes the exact separate-layer/callback split. The UI review independently says a black or mis-layered host canvas could pass, and specifically asks to capture the actual `LFHostView`/window. The requested gap is therefore documented in two independent review artifacts; test 25 is the unresolved automated item.
  implication: This is an acceptance/evidence integration omission, not evidence of a palette conversion defect or an observed black-screen runtime failure.

- timestamp: 2026-11-03T10:11:40Z
  checked: `tests/installed-macos-host/LFHost.h`, `tests/installed-consumer/muhtari_oracle.h`, and `.planning/STATE.md`
  found: The installed-host header exposes immutable frame/session values, not an AppKit view or capture API; source search finds `LFHostView` only in `main.m`. The existing independent Muhtari startup oracle identifies a deterministic generated frame: after port-0 fire, pixels before (64,224) are index 0x00 and the changed region is index 0x11; the display test separately checks resulting literal RGB at (64,224) as (58,43,0,255). STATE.md's v1.2 blocker says the latest run includes “actual display-pixel evidence” and says actual layer capture verifies the display path, which conflates that separate test layer with production-view evidence contradicted by UAT/VERIFICATION.
  implication: A host-internal test seam can use the existing lawful generated fixture and known diagnostic frame to capture the actual production view after presentation, compare independent literal RGB and 320:242 fit/letterbox geometry, and export a smoke marker. The current public/private host API offers no such seam. The contradictory state sentence is stale/overbroad phase bookkeeping, not proof of production-view capture.

- timestamp: 2026-11-03T10:12:43Z
  checked: `LFInputState.m:4-8,59-65`, `main.m:425-431,849-850,1246-1367`, and `LFDisplayTests.m:507-508`
  found: `LFInputState`'s `_buttons` field starts at zero, and `main.m` passes its current value to a newly opened session; the native smoke's argument set has no input mask/keypress test mode. By contrast, `host_display` explicitly calls `setInputButtons:0x0001` before opening the same generated fixture. The independent startup oracle defines that input's deterministic diagnostic: index 0x00 above row 224 and left of column 64, then index 0x11 from (64,224) through the bottom edge; the literal RGB at the transition is (58,43,0,255).
  implication: Simply adding a pixel readback to the current smoke is insufficient as positive color evidence: current smoke starts with released input and its own UI audit saw a black canvas. The minimal relocated-host oracle also needs a narrow test-only way to select the known diagnostic input before the first advance.

## Resolution

root_cause: "`host_display` sets deterministic port-0 fire but captures an independently constructed layer without compiling/instantiating private `LFHostView`; native app smoke uses released input (zero) and records presentation completion/exit only, with no pixel or raster readback."
fix: "The diagnose-only session did not apply the fix. Phase 7 Plan 07-07 later added a private relocated-smoke input selector, capture and assertions on the actual production `LFHostView`, and mandatory report/log evidence with RGB, geometry and marker negative controls. No public SDK surface changed."
verification: "Resolved by the recorded canonical run in 07-07-SUMMARY.md and UAT test 25. The relocated production-view report `build/check/relocation-reports/relocate-libfuturo-relocate.fPVn1f.txt` has SHA-256 `73594ef7d2bea84ff818493d04499e2701d64b0d2272dee9a35ee4546aa11e80`; its required production-view marker is present. UAT records literal startup RGBA, actual 320:242 fit/letterboxing, nearest-pixel checks, RGB/geometry corruption controls and missing/changed-marker controls passing. The refreshed Phase 7 verifier records 27/27 must-haves passed, and the v1.2 milestone audit records no blocking gaps. No new test run was performed during milestone closeout."
files_changed: [.planning/debug/resolved/production-host-view-pixel-evidence.md]

follow_up_plan: "Phase 7 Plan 07-07; the diagnosed gap was resolved after this diagnose-only session returned."
