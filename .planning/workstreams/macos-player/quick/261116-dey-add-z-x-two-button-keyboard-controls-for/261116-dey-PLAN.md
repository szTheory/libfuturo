---
phase: quick-261116-dey
plan: "01"
type: execute
wave: 1
depends_on: []
files_modified:
  - src/macos-host/LFInputState.m
  - src/macos-host/LFHostApplication.m
  - tests/installed-macos-host/LFInputTests.m
  - tests/installed-macos-host/LFHostInputTests.m
  - docs/native-macos-host.md
  - scripts/check-macos-player.sh
autonomous: true
requirements: []
tags: [macos, atari-7800, controls]
estimate:
  tokens: 9000
  raw_tokens: 9000
  tasks: 1
  confidence: low
must_haves:
  truths:
    - Player 1 can use Z for right fire and X for left fire, independently and together.
    - Space continues to trigger Player 1 right fire as a compatibility alias.
    - Player 2 F/G, Reset R/Command-R, focus-loss release, and all emulator/API input masks remain unchanged.
    - The visible footer, its accessibility help, and the native player guide show Z/X as the primary pair and identify Space as an alias.
  artifacts:
    - path: src/macos-host/LFInputState.m
      provides: Physical and typed Z mappings to Player 1 Button 1 while retaining Space and X.
    - path: tests/installed-macos-host/LFInputTests.m
      provides: Regression coverage for physical and typed Z, simultaneous Z/X holds, releases, and focus-loss clearing.
    - path: tests/installed-macos-host/LFHostInputTests.m
      provides: Installed-session proof that Z/X and the Space alias reach the expected two-button input path.
    - path: src/macos-host/LFHostApplication.m
      provides: Visible and accessible controls legend with Space labeled as a right-fire alias.
    - path: docs/native-macos-host.md
      provides: User guidance naming Z/X as the primary Player 1 fire pair and Space as an alias.
  key_links:
    - from: src/macos-host/LFInputState.m
      to: tests/installed-macos-host/LFInputTests.m
      via: Physical key code 6 and typed character z both resolve to Button 1 bit 0; X continues to resolve to bit 1.
    - from: src/macos-host/LFInputState.m
      to: tests/installed-macos-host/LFHostInputTests.m
      via: Serialized native keyboard events produce the expected guest-visible single and combined fire states.
    - from: src/macos-host/LFHostApplication.m
      to: docs/native-macos-host.md
      via: Footer wording, accessibility help, and guide describe the same primary bindings and compatibility alias.
---

<objective>
Add Z/X as the primary two-button keyboard layout for single-player Atari 7800 use, preserving Space as right fire for existing players.

Purpose: Give Player 1 a conventional two-letter fire pair without changing the core input contract or other controls.
Output: Updated key mapping, focused host and installed-session regression coverage, and aligned visible/accessibility/user guidance.
</objective>

<context>
@.planning/workstreams/macos-player/STATE.md
@.planning/WORKFLOW.md
@.planning/skills/libfuturo-workflow/SKILL.md
@src/macos-host/LFInputState.m
@src/macos-host/LFHostApplication.m
@tests/installed-macos-host/LFInputTests.m
@tests/installed-macos-host/LFHostInputTests.m
@docs/native-macos-host.md
@scripts/check-macos-player.sh
</context>

<tasks>

<task type="auto" tdd="true">
  <name>Add Z as Player 1 right fire and preserve the Space alias</name>
  <files>src/macos-host/LFInputState.m, src/macos-host/LFHostApplication.m, tests/installed-macos-host/LFInputTests.m, tests/installed-macos-host/LFHostInputTests.m, docs/native-macos-host.md, scripts/check-macos-player.sh</files>
  <behavior>
    - Physical Z at macOS key code 6 and typed letter z each set Player 1 Button 1 bit 0; physical X and typed letter x continue to set Player 1 Button 2 bit 1.
    - Holding Z and X together produces mask 0x0003, releasing either preserves the other, and releasing both returns to zero.
    - Space continues to set right fire and composes correctly with X; first-responder, window, and application focus loss clear held Z/X input using the existing input-state lifecycle.
    - Player 2 F/G and Reset R/Command-R mappings and existing public masks remain unchanged.
    - The installed host route observes Z, X, their combined state, releases, and the Space alias through the existing generated two-button diagnostic.
    - Footer text, accessibility help, guide, and documentation contract call Z/X the primary pair and describe Space as an alias.
  </behavior>
  <action>Add physical key code 6 for Z and typed-character fallback for z, mapping both to the existing Player 1 Button 1 bit. Preserve Space on that same bit, X on Player 1 Button 2, Player 2 F/G, and Reset handling; do not edit API declarations, profile masks, or emulator mappings and do not add Pause behavior. Extend the LFInputTests mapping and typed-letter cases, including simultaneous Z/X, independent key-up, Space alias composition, and held-key clearing on focus loss. Extend LFHostInputTests' existing generated two-button guest session to exercise Z and retain a direct Space-alias assertion, using the fixture/session machinery already in that file. Update both footer construction paths and accessibility help to show Player 1 Z right / X left with Space identified as an alias, retaining the measured footer-width calculation. Update the native guide's controls table, keyboard-layout description, and manual examples so Z/X are primary and Space is called out as equivalent right fire. Adjust check-macos-player.sh documentation assertions to require the new labels and alias language. Keep unrelated dirty changes intact.</action>
  <verify>
    <automated>./scripts/check-macos-player.sh --build &amp;&amp; ./scripts/check-macos-player.sh --tests '^(host_input|host_input_session|native_open_retry)$' &amp;&amp; ./scripts/check-macos-player.sh --docs &amp;&amp; git diff --check -- src/macos-host/LFInputState.m src/macos-host/LFHostApplication.m tests/installed-macos-host/LFInputTests.m tests/installed-macos-host/LFHostInputTests.m docs/native-macos-host.md scripts/check-macos-player.sh</automated>
  </verify>
  <done>Automated input-state and installed-session checks prove physical and typed Z, independent Z/X holds, release and focus clearing, and the continuing Space alias. Player 2 and Reset behavior plus all emulator/API masks are preserved; visible/accessibility guidance and the user guide identify Z/X as primary. Report the local development app install result from --build, including the existing defer behavior if the app is running.</done>
</task>

</tasks>

<source_audit>
| Source | Item | Coverage |
|---|---|---|
| GOAL | Add Z/X two-button keyboard controls for single-player Atari 7800 gameplay | Task 1 |
| REQ | Quick task has no ROADMAP requirement IDs; its complete stated behavior is covered by Task 1 | Task 1 |
| RESEARCH | Existing native key mapping, generated two-button guest fixture, and focus-clearing lifecycle support this bounded extension without new dependencies | Task 1 |
| CONTEXT | Z/X are the primary pair; Space remains a right-fire alias; preserve Player 2 F/G, Reset R/Command-R, and all API masks | Task 1 |

No Pause implementation is included in this task.
</source_audit>

<threat_model>
## Trust Boundaries

| Boundary | Description |
|----------|-------------|
| Native keyboard events to emulated input | Host key state maps into the existing public input mask and guest controller state. |

## STRIDE Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation Plan |
|-----------|----------|-----------|----------|-------------|-----------------|
| T-261116-dey-01 | Tampering | Keyboard-to-button mapping | low | mitigate | Keep the new alias on the existing Button 1 bit and prove mappings, combined holds, releases, and focus clearing with current native and installed-session tests. |
| T-261116-dey-02 | Tampering | User-visible control guidance | low | mitigate | Assert the updated Z/X primary labels and Space alias in the documentation check and keep footer accessibility help aligned. |

No package or dependency installation is part of this task.
</threat_model>

<verification>
Run the focused macOS player build, which also updates the ad-hoc development app in `~/Applications/LibFuturo.app` after successful build checks; the existing installer defers replacement if that app is running. Then run the installed host input/session and open-retry checks, documentation assertions, and whitespace validation. Do not run a game ROM or change the public/API input mask.
</verification>

<success_criteria>
Player 1 has primary Z/X fire controls, Space remains a working right-fire alias, automated checks cover both event forms and held-key lifecycle, and UI/accessibility/docs agree. Existing Player 2, Reset, and emulator/API contracts remain unchanged.
</success_criteria>

<output>
Create `.planning/workstreams/macos-player/quick/261116-dey-add-z-x-two-button-keyboard-controls-for/261116-dey-SUMMARY.md` with the implementation outcome, focused verification evidence, local development app install result, and any remaining limitation.
</output>
