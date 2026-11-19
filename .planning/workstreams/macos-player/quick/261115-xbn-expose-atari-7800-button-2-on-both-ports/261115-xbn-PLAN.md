---
phase: quick-261115-xbn
plan: "01"
type: execute
wave: 1
depends_on: []
files_modified:
  - include/libfuturo/libfuturo.h
  - src/muhtari_adapter.c
  - src/macos-host/LFInputState.m
  - src/macos-host/LFHostSession.m
  - src/macos-host/LFHostApplication.m
  - tests/installed-consumer/muhtari_two_button_fixture.h
  - tests/installed-consumer/muhtari_session.c
  - tests/installed-consumer/muhtari_save.c
  - examples/muhtari/main.c
  - tests/installed-macos-host/LFInputTests.m
  - tests/installed-macos-host/LFHostInputTests.m
  - tests/installed-macos-host/LFHostTests.m
  - tests/installed-macos-host/CMakeLists.txt
  - CMakeLists.txt
  - tests/installed-consumer/CMakeLists.txt
  - docs/muhtari-profile.md
  - docs/native-macos-host.md
  - cmake/ValidateMuhtariDocs.cmake
  - scripts/check-macos-player.sh
autonomous: true
requirements: [INPUT-01, DOC-01]
tags: [macos, atari-7800, controls]
estimate:
  tokens: 19000
  raw_tokens: 38000
  tasks: 3
  confidence: med
must_haves:
  truths:
    - Player 1 can independently press right fire with Space and left fire with X, including both together.
    - Player 2 can independently press right fire with F and left fire with G, including both together.
    - The API 7 default drives two-button ProLine pins on both ports, rather than merely echoing new input bits.
    - Existing directions, one-button game input, R, and the Game Reset pulse continue working.
    - API 8 and the battery diagnostic keep their existing masks and device topology.
    - The visible legend and user guide identify both fire buttons without claiming named-game qualification.
  artifacts:
    - path: src/muhtari_adapter.c
      provides: API 7 default ProLine topology and Button 2 mapping at bits 1 and 9.
    - path: tests/installed-consumer/muhtari_two_button_fixture.h
      provides: Project-owned two-button pin diagnostic with independent expected output.
    - path: src/macos-host/LFInputState.m
      provides: X and G left-fire controls alongside Space and F right-fire controls.
    - path: tests/installed-macos-host/LFHostInputTests.m
      provides: Keyboard-to-installed-core button-pin observations and release checks.
    - path: docs/native-macos-host.md
      provides: Clear left/right fire bindings and preserved Reset guidance.
  key_links:
    - from: src/macos-host/LFInputState.m
      to: src/muhtari_adapter.c
      via: Keyboard bits 1 and 9 are accepted by the API 7 profile and mapped to MUHTARI_BUTTON_2.
    - from: src/muhtari_adapter.c
      to: tests/installed-consumer/muhtari_two_button_fixture.h
      via: Both load-time and per-frame device selections use ProLine for the API 7 default.
    - from: tests/installed-macos-host/LFHostInputTests.m
      to: tests/installed-consumer/muhtari_two_button_fixture.h
      via: Native input is sampled before serialized advance and checked against guest-visible two-button pin output.
---

<objective>
Make the Atari 7800 player's two standard fire actions usable on both controller ports.

The user confirms Reset starts Commando and restarts Double Dragon, while attacks remain unavailable. The pinned Muhtari documentation identifies Button 1 as physical right fire and Button 2 as left fire; the current adapter maps only Button 1 and forces a one-button joystick. Commando's manual assigns shooting to left fire and grenades to right fire; Double Dragon's manual assigns punch to left and kick to right. This task exposes both actions through the API 7 default and native keyboard, then verifies the actual guest-visible pins with generated content.

No private game file or path is needed. Preserve the existing dirty worktree and the earlier Quit and Reset changes; do not stage, commit, clean, reset, switch branches, or create worktrees. Leave the blocked release gates and ROADMAP unchanged.
</objective>

<context>
@.planning/workstreams/macos-player/STATE.md
@.planning/workstreams/macos-player/REQUIREMENTS.md
@.planning/workstreams/macos-player/milestones/v1.0-MILESTONE-CONTEXT.md
@.planning/WORKFLOW.md
@.planning/skills/libfuturo-workflow/SKILL.md
@src/muhtari_adapter.c
@src/macos-host/LFInputState.m
@src/macos-host/LFHostSession.m
@tests/installed-consumer/muhtari_fixture.h
@tests/installed-consumer/muhtari_oracle.h
@tests/installed-macos-host/LFInputTests.m
@tests/installed-macos-host/LFHostInputTests.m
@build/macos-player-sdk/_deps/muhtari-src/docs/hardware/controllers.md
</context>

<assumption_delta_decision>
Primary noun: the selected API 7 Atari 7800 controller. Decision: promote the two-button ProLine controller as that default, because both standard fire actions are required for play. Preserve the separate API 8 joystick profiles and battery diagnostic variants. Retain the existing API 7 configuration selector as a documented historical identifier so existing callers continue resolving it; document its actual ProLine topology. No controller-family selection UI or additional platform is introduced.
</assumption_delta_decision>

<discovery>
Level 0: existing native key mapping, public input-mask validation, pinned Muhtari load/input calls, and generated fixture patterns suffice. No new dependency or external service is introduced. This extends the already integrated Muhtari Button 2 and ProLine capabilities; there is no new external API integration or database schema work. Quick mode retains one plan with three focused tasks; the larger file list consists of exact-mask assertions and test registrations for this one input contract.

The established input architecture is already proven, so use the existing end-to-end route and expand its behavior. Tests must observe the actual ProLine pin result: a successful lf_set_input and echoed sampled_buttons alone cannot establish that a game can see either button.
</discovery>

<tasks>

<task type="tracer">
  <name>Wire both native fire actions through the selected API 7 controller</name>
  <files>include/libfuturo/libfuturo.h, src/muhtari_adapter.c, src/macos-host/LFInputState.m, src/macos-host/LFHostSession.m, src/macos-host/LFHostApplication.m, tests/installed-consumer/muhtari_session.c, tests/installed-consumer/muhtari_save.c, examples/muhtari/main.c, tests/installed-macos-host/LFInputTests.m, tests/installed-macos-host/LFHostTests.m, tests/installed-macos-host/CMakeLists.txt, CMakeLists.txt, tests/installed-consumer/CMakeLists.txt</files>
  <action>Implement INPUT-01's two-button extension. Expand only API 7 default muhtari-ntsc-v1 to mask 0x1F3F3: port 0 bit 0 right/Button 1, bit 1 left/Button 2; port 1 equivalents at bits 8 and 9; directions and Reset keep their bits. Map each new bit to MUHTARI_BUTTON_2. For the API 7 default, select MUHTARI_PORT_PROLINE consistently in both muhtari_load's media.port fields and make_core_input's device fields; changing only one will leave the route inconsistent. Preserve API 8 masks/device selections and the API 7 battery diagnostic's joystick/SaveKey topology and 0xF1 mask. Update exact API 7 profile assertions in the session, save consumer, example, native session, and native host test. Replace bits 1 and 9 in the unsupported-bit refusal loop with the remaining genuinely unsupported bits; truthfully update its output count and directly corresponding root/installed CTest regexes without touching unrelated registration hunks. Add physical-key and typed-letter mappings X (key code 7) to bit 1 and G (key code 5) to bit 9. Keep Space/F as right fire, R as Reset, and the existing menu pulse. Extend LFInputTests for both keys, independent simultaneous buttons, release and focus loss; its current unmapped-key cases use X and must move to a genuinely unmapped key. Update its truthful CTest mapping count. Update both footer string construction paths so Player 1 and Player 2 left/right buttons are visible and accessible, and use the existing measured minimum-window geometry rather than a guessed width.</action>
  <verify><automated>./scripts/check-macos-player.sh --build &amp;&amp; ./scripts/check-macos-player.sh --tests '^(host_input|host_input_session|native_open_retry)$'</automated></verify>
  <done>X/G and Space/F reach the two independent button bits, the API 7 default selects ProLine consistently, profile assertions and unsupported-bit checks agree, and existing host input/open/Reset checks pass.</done>
</task>

<task type="auto" tdd="true">
  <name>Prove both fire buttons reach the emulated controller pins</name>
  <files>tests/installed-consumer/muhtari_two_button_fixture.h, tests/installed-consumer/muhtari_session.c, tests/installed-macos-host/LFHostInputTests.m, tests/installed-macos-host/CMakeLists.txt</files>
  <behavior>
    - A generated 7800 program enables two-button mode and emits independently predictable raw video values for right/left fire on each port.
    - Each single button, both buttons on a port, cross-port combinations, and releases produce their exact expected values through public lf_set_input and lf_advance.
    - X/G native events and existing Space/F events produce the same guest-visible values through the installed session boundary.
    - Restoring the old joystick device or removing either Button 2 mapping causes this diagnostic check to fail.
  </behavior>
  <action>Add a separate project-owned generated fixture helper in muhtari_two_button_fixture.h. Preserve the existing muhtari_fixture.h image bytes, digest, startup oracle, and PCM literals because API 8 and other existing consumers depend on them. The new program must enable ProLine two-button mode with the documented CTLSWB/SWCHB pin configuration, then read INPT0/INPT1 for port 0 and INPT2/INPT3 for port 1 and encode the four independent D7 button states in deterministic background values. Specify expected values from that instruction recipe and the documented pin polarity, independently of observed emulator output. Use steady frames or an explicitly derived stable pixel region so startup scan timing is not assumed. Extend the existing source/public consumer session run to create a fresh instance and execute this additional diagnostic, checking exact guest output as well as sampled mask. Extend host_input_session with a fresh second session and build-only temporary generated fixture to exercise X/Space and G/F independently, together, and on release; clean up only that owned temporary file. Retain the existing keyboard/Reset/PCM sequence. Update the host CTest output contract to require the new pin checks. Establish one bounded negative control by temporarily testing the old joystick selection or omitted Button 2 mapping in a task-local scratch build or reversible local hunk, require the new test to fail, restore the final source immediately, and rerun the focused checks after restoration. Never change shared dirty hunks for the control and never use a personal ROM.</action>
  <verify><automated>./scripts/check-macos-player.sh --build &amp;&amp; ctest --test-dir build/macos-player-sdk --no-tests=error -R '^(muhtari_session|muhtari_load_refusals|muhtari_frame_boundaries)$' --output-on-failure &amp;&amp; ./scripts/check-macos-player.sh --tests '^(host_input|host_input_session|native_open_retry)$'</automated></verify>
  <done>The source/public consumer and installed native-host routes observe all four independent ProLine button pins and releases, and a recorded negative control demonstrates that the former device/mapping defect is caught.</done>
</task>

<task type="auto">
  <name>Document the playable controls and finish focused qualification</name>
  <files>docs/muhtari-profile.md, docs/native-macos-host.md, cmake/ValidateMuhtariDocs.cmake, scripts/check-macos-player.sh</files>
  <action>Implement DOC-01's controls update. Document the API 7 default 0x1F3F3 mask and ProLine topology, explicitly identifying Button 1 as physical right and Button 2 as left; explain the retained historical configuration identifier. Keep the separate API 8 and diagnostic topology descriptions accurate. Update the native guide's table to Player 1 arrows, Space right fire, X left fire and Player 2 W/A/S/D, F right fire, G left fire, with R and Game Reset preserved. Explain the manual-defined examples as guidance: Commando X shoots and Space throws grenades; Double Dragon X punches and Space kicks. Link the two primary manuals already recorded in milestone context, and state these mappings are documented actions rather than a completed retail-title compatibility test. Add direct documentation-contract requirements for both new bindings and ProLine semantics. Run the final build and focused tests after the last implementation/test edit; local install uses the existing build hook and its normal running-app defer behavior. Keep the private game path and bytes out of artifacts. Record test commands, actual results, any install defer, the independent negative control, and the remaining title-dogfood limitation in the task summary. Preserve the shared worktree without committing overlapping changes.</action>
  <verify><automated>./scripts/check-macos-player.sh --docs &amp;&amp; ./scripts/check-macos-player.sh --build &amp;&amp; ctest --test-dir build/macos-player-sdk --no-tests=error -R '^(muhtari_session|muhtari_load_refusals|muhtari_frame_boundaries)$' --output-on-failure &amp;&amp; ./scripts/check-macos-player.sh --tests '^(host_input|host_input_session|native_open_retry)$' &amp;&amp; cmake -DPROJECT_ROOT=. -P cmake/ValidateMuhtariDocs.cmake &amp;&amp; git diff --check HEAD -- include/libfuturo/libfuturo.h src/muhtari_adapter.c src/macos-host/LFInputState.m src/macos-host/LFHostSession.m src/macos-host/LFHostApplication.m tests/installed-consumer/muhtari_session.c tests/installed-consumer/muhtari_save.c examples/muhtari/main.c tests/installed-macos-host/LFInputTests.m tests/installed-macos-host/LFHostInputTests.m tests/installed-macos-host/LFHostTests.m tests/installed-macos-host/CMakeLists.txt CMakeLists.txt tests/installed-consumer/CMakeLists.txt docs/muhtari-profile.md docs/native-macos-host.md cmake/ValidateMuhtariDocs.cmake scripts/check-macos-player.sh</automated></verify>
  <done>The visible controls and reference docs agree with the tested button pins; final focused checks pass, the local app is updated or its existing running-app defer is accurately reported, and the summary records preserved uncommitted work plus the remaining title-specific observation.</done>
</task>

</tasks>

<threat_model>
## Trust Boundaries

| Boundary | Description |
|----------|-------------|
| Native keyboard to public input to core | Host events cross the profile mask and select physical controller pin behavior. |
| Personal content to project evidence | Only generated content enters fixtures, logs, and artifacts; no private game path or bytes are required. |

## STRIDE Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation Plan |
|-----------|----------|-----------|----------|-------------|-----------------|
| T-261115-xbn-01 | Tampering | Controller topology and mask | low | mitigate | Keep profile-specific masks, load/input topology consistent, and verify independent pins with generated guest code plus a negative control. |
| T-261115-xbn-02 | Information Disclosure | Fixture and evidence paths | medium | mitigate | Generate project-owned test bytes only and record no personal ROM path, content, screenshot, or account identity. |
| T-261115-xbn-03 | Tampering | Shared dirty checkout | medium | mitigate | Patch only listed paths, preserve prior hunks, and restore only the precise task-owned negative-control hunk before final checks. |

ASVS level 1; high findings block completion. This task installs no new package or dependency.
</threat_model>

<source_audit>
| Source | Item | Coverage |
|---|---|---|
| GOAL | Both standard fire actions usable on both ports | Tasks 1 and 2 |
| REQ | INPUT-01 keyboard sampling, independent holds, focus release | Tasks 1 and 2 |
| REQ | DOC-01 accurate controls and bounded claims | Task 3 |
| RESEARCH | Parent-confirmed pinned Muhtari Button 1/right and Button 2/left, ProLine topology | Tasks 1 and 2 |
| CONTEXT | User reports Reset works while attacks do not | Tasks 1 and 2 |
| CONTEXT | Preserve API 8, battery diagnostic, Reset, Quit, and dirty work | All tasks |

No separate research or CONTEXT artifact was requested in standard Quick mode. Broader controller devices, pause/settings, other systems, and blocked public-release work are outside this focused task.
</source_audit>

<verification>
Use generated content to prove the full key-to-guest-pin route. A sampled input-mask echo alone is insufficient. Reuse the focused build, source consumer, installed host, and documentation commands above; run a single bounded negative control for the original device/mapping defect. Do not repeat private-ROM diagnostics or full unrelated workstream qualification.
</verification>

<success_criteria>
Player 1 has independently usable X left fire and Space right fire, Player 2 has G left fire and F right fire, both ports use the API 7 ProLine device, and generated tests catch either swapped/missing buttons or the old one-button device. Existing controls, Reset, API 8, and the battery diagnostic retain their specified behavior. Final build/tests/docs agree and current local-install status is recorded truthfully.
</success_criteria>

<output>
Create `.planning/workstreams/macos-player/quick/261115-xbn-expose-atari-7800-button-2-on-both-ports/261115-xbn-SUMMARY.md` with implementation, focused evidence, negative-control result, local-install result, and any remaining limitation.
</output>
