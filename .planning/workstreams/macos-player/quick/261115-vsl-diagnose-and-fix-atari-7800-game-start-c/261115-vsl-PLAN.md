---
phase: quick-261115-vsl
plan: "01"
type: execute
wave: 1
depends_on: []
files_modified:
  - src/muhtari_adapter.c
  - include/libfuturo/libfuturo.h
  - tests/installed-consumer/muhtari_session.c
  - tests/installed-consumer/muhtari_save.c
  - examples/muhtari/main.c
  - docs/muhtari-profile.md
  - cmake/ValidateMuhtariDocs.cmake
  - src/macos-host/LFHost.h
  - src/macos-host/LFHostSession.m
  - src/macos-host/LFInputState.m
  - src/macos-host/LFHostApplication.m
  - tests/installed-macos-host/LFHostInputTests.m
  - tests/installed-macos-host/CMakeLists.txt
  - tests/installed-macos-host/LFHostTests.m
  - docs/native-macos-host.md
autonomous: true
requirements: []
tags: [macos, atari-7800, controls]
estimate:
  tokens: 36000
  raw_tokens: 36000
  tasks: 3
  confidence: low
must_haves:
  truths:
    - The selected muhtari-ntsc-v1 profile accepts a distinct console Reset input while retaining the existing Button 1 and direction mappings.
    - The native player exposes Reset through the keyboard and a standard Game menu action.
    - Reset reaches the core through one normal serialized frame advance and is then released.
    - Generated-fixture regression checks cover the public input and native host routes without storing personal game files or paths.
    - The player guide describes the Reset control without claiming that any named retail title is qualified.
  artifacts:
    - path: src/muhtari_adapter.c
      provides: muhtari-ntsc-v1 Reset switch mapping into Muhtari's core input.
    - path: tests/installed-consumer/muhtari_session.c
      provides: Public installed-consumer coverage for accepted Reset input and profile mask.
    - path: src/macos-host/LFHostApplication.m
      provides: A Game menu Reset action and its keyboard shortcut.
    - path: tests/installed-macos-host/LFHostInputTests.m
      provides: Keyboard and single-frame reset-pulse regression coverage.
    - path: docs/native-macos-host.md
      provides: User-facing key and menu instructions.
  key_links:
    - from: include/libfuturo/libfuturo.h
      to: src/muhtari_adapter.c
      via: The public muhtari-ntsc-v1 input bit denotes the console Reset switch and maps to Muhtari's switch field.
    - from: src/macos-host/LFInputState.m
      to: src/macos-host/LFHostSession.m
      via: The keyboard Reset state joins normal serialized frame input; the menu pulse is released after one sampled frame.
    - from: src/macos-host/LFHostApplication.m
      to: src/macos-host/LFHostSession.m
      via: Game > Reset requests the same bounded pulse as the keyboard control.
---

<objective>
Give the native Atari 7800 player an explicit console Reset control for the documented Commando start sequence.

Purpose: Space is already delivered as player-one Button 1 and F is player-two Button 1, but the selected public profile has no console switch input. Commando's manual says Reset or fire begins play; exposing the distinct Reset switch gives the player the documented action without mislabeling F as a player-one control.
Output: A profile-scoped Reset input, a native keyboard and Game menu action, generated-fixture regression coverage, and updated control guidance.

Scope adjustment: include `tests/installed-macos-host/CMakeLists.txt` in the task-owned files so its CTest output contract can track the expanded Reset sample count. The API 7 example/save assertions are also task-owned; API 8 and web diagnostic contracts remain unchanged.
</objective>

<context>
@.planning/workstreams/macos-player/STATE.md
@.planning/workstreams/macos-player/milestones/v1.0-MILESTONE-CONTEXT.md
@include/libfuturo/libfuturo.h
@src/muhtari_adapter.c
@src/macos-host/LFInputState.m
@src/macos-host/LFHostSession.m
@src/macos-host/LFHostApplication.m
@tests/installed-consumer/muhtari_session.c
@tests/installed-macos-host/LFHostInputTests.m
@docs/muhtari-profile.md
@docs/native-macos-host.md
</context>

<tasks>

<task type="feature">
  <name>Add a distinct Reset switch to the selected public Muhtari profile</name>
  <files>include/libfuturo/libfuturo.h, src/muhtari_adapter.c, tests/installed-consumer/muhtari_session.c, tests/installed-consumer/muhtari_save.c, examples/muhtari/main.c, docs/muhtari-profile.md, cmake/ValidateMuhtariDocs.cmake</files>
  <action>Confirm the installed Muhtari declaration for `MUHTARI_SWITCH_RESET`, then reserve a non-port bit for the console switch in API 7 profile `muhtari-ntsc-v1`; keep port bit 1 available for a future second controller button. Preserve API 8 profile `muhtari-ntsc-v2` at `0xF1F1` and preserve the web diagnostic profile at `0xF1` with a profile-specific compile-time input mask. Map the API 7 bit to Muhtari's global Reset switch. Extend the generated-fixture installed consumer to prove the profile advertises and accepts Reset and still rejects an unsupported bit; update all API 7 exact-mask assertions in the example and save consumer. Update public input comments, the Muhtari profile table, and its documentation validator. The one-off scratch ROM reproduction already happened during prior diagnostics; do not repeat it or record the private path. Reproducible fixture tests must use the repository's generated content.</action>
  <verify><automated>./scripts/check-macos-player.sh --build</automated></verify>
  <done>The `muhtari-ntsc-v1` public contract exposes a separate console Reset switch, maps it into the Muhtari core, rejects unsupported inputs as before, documents the bit, and leaves API 8 profile contracts unchanged.</done>
</task>

<task type="feature">
  <name>Expose a bounded Reset control in the native player</name>
  <files>src/macos-host/LFHost.h, src/macos-host/LFHostSession.m, src/macos-host/LFInputState.m, src/macos-host/LFHostApplication.m, tests/installed-macos-host/LFHostInputTests.m, tests/installed-macos-host/CMakeLists.txt</files>
  <action>Map the R key to the distinct Reset input for a held keyboard press. Add a native Game > Reset command with Command-R that queues exactly one Reset sample on the session's existing serialized frame schedule, then releases it automatically; do not perform an extra guest advance or inject Reset into ongoing input after that frame. Keep input release behavior on key-up and focus loss, and use the existing test-only app contract hooks to assert the menu title, target/action, and shortcut. Extend the generated-fixture host session test to observe the Reset sample followed by the normal released mask.</action>
  <verify><automated>./scripts/check-macos-player.sh --build &amp;&amp; ./scripts/check-macos-player.sh --tests '^(host_input|host_input_session|native_open_retry)$'</automated></verify>
  <done>R can hold the console Reset switch, Game > Reset (Command-R) produces one serialized reset sample and releases it, and generated-fixture tests fail if either route regresses.</done>
</task>

<task type="auto">
  <name>Document Reset and qualify the focused macOS player path</name>
  <files>tests/installed-macos-host/LFHostTests.m, tests/installed-macos-host/CMakeLists.txt, docs/native-macos-host.md</files>
  <action>Update the native host's selected-profile assertion for the expanded `muhtari-ntsc-v1` mask. Document R and Game > Reset (Command-R) alongside the existing player controls, and make the profile assertion fail if the mask no longer includes the Reset bit. Keep the guide scoped to the available profile and avoid claims that Commando or other named games have passed compatibility qualification.</action>
  <verify><automated>./scripts/check-macos-player.sh --docs &amp;&amp; ./scripts/check-macos-player.sh --build &amp;&amp; ./scripts/check-macos-player.sh --tests '^(host_input|host_input_session|native_open_retry)$' &amp;&amp; git diff --check HEAD -- src/muhtari_adapter.c include/libfuturo/libfuturo.h tests/installed-consumer/muhtari_session.c tests/installed-consumer/muhtari_save.c examples/muhtari/main.c docs/muhtari-profile.md cmake/ValidateMuhtariDocs.cmake src/macos-host/LFHost.h src/macos-host/LFHostSession.m src/macos-host/LFInputState.m src/macos-host/LFHostApplication.m tests/installed-macos-host/LFHostInputTests.m tests/installed-macos-host/LFHostTests.m tests/installed-macos-host/CMakeLists.txt docs/native-macos-host.md</automated></verify>
  <done>The focused documentation and build checks pass; native host tests cover keyboard/mixed inputs, serialized Reset pulse, menu contract, and existing open/retry behavior.</done>
</task>

</tasks>

<threat_model>
## Trust Boundaries

| Boundary | Description |
|----------|-------------|
| Keyboard/menu input to core | Local host actions become guest input through the public Muhtari profile and serialized session. |
| User content to diagnostics | A caller-selected local game may be used only for an ephemeral reproduction; no bytes or private path may be written to tracked files or logs. |

## STRIDE Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation Plan |
|-----------|----------|-----------|----------|-------------|-----------------|
| T-261115-vsl-01 | Tampering | Muhtari input mask | low | mitigate | Keep the Reset bit distinct from controller ports, validate accepted/unsupported bits at the installed consumer boundary, and leave the diagnostic profile mask narrow. |
| T-261115-vsl-02 | Information Disclosure | Scratch content diagnostic | medium | mitigate | Do not persist or log game bytes, private paths, or account information; use generated project fixtures for committed tests. |
</threat_model>

<verification>
Run `./scripts/check-macos-player.sh --build` for the installed consumer and product build, then run `./scripts/check-macos-player.sh --docs` and the focused host input/open-retry tests. Check `git diff --check HEAD -- <task-owned paths>` so unrelated dirty files do not affect the result. The one-off scratch ROM reproduction was already performed during prior diagnostics and must not be repeated. Any existing title observation remains local dogfooding only and does not qualify named-title compatibility.
</verification>

<success_criteria>
Commando's documented Reset action is available through the native player and public selected profile, its input is sent for one normal serialized frame, controls and profile documentation agree, and all generated-fixture consumer/host checks pass.
</success_criteria>

<output>
Create `.planning/workstreams/macos-player/quick/261115-vsl-diagnose-and-fix-atari-7800-game-start-c/261115-vsl-SUMMARY.md` when done.
</output>
