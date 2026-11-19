# Integration Check — macOS Player v1.1

**Audited:** 2026-11-19  
**Scope:** Phase 03 plan contracts and current source wiring. Read-only source audit; no tests or builds were run. Recorded phase results below were not rerun.

## Wiring Summary

**Connected:** 7 runtime connection groups verified  
**Orphaned:** 0 key exports  
**Missing:** 0 required runtime connections  
**Blockers:** 0  
**Warnings:** 3 evidence gaps

The milestone has one completed phase, so there are no phase-to-phase dependencies. The four plans do form a connected vertical path:

1. `LF_MUHTARI_NTSC_V1_INPUT_CONSOLE_SELECT` is declared in `include/libfuturo/libfuturo.h:78-80`. `src/muhtari_adapter.c:254-269` uses the profile/configuration mask for profile metadata and `lf_set_input` validation; `:691-739` maps it to `MUHTARI_SWITCH_SELECT`, and `:801-805` submits that mapped input to Muhtari before guest work.
2. The public source consumer calls the installed API shape against the source build and checks the generated guest’s released/asserted/released image oracle in `tests/installed-consumer/muhtari_session.c:446-523`.
3. The relocation route builds and runs the downstream consumer against the moved installed package, requires the Select marker, and records its executable identity in `tests/installed-consumer/relocate-consumer.sh:655-659,1114-1130`.
4. The native product explicitly loads the installed `libfuturo::libfuturo` package in `src/macos-host/CMakeLists.txt:84-92,140-150`. Its AppKit `Game > Select` item is a real target/action with an accessibility label and no key equivalent in `src/macos-host/LFHostApplication.m:1458-1465`.
5. `canSelectGame`, menu validation, and dispatch check ready/advancing state and recheck session identity/capability (`LFHostApplication.m:1827-1847,2096-2105`). The session accepts a synchronized one-shot flag only for the supported profile, strips Select from held-key state, submits `lf_set_input` before `lf_advance`, and consumes the flag only after one successful guest unit (`LFHostSession.m:314-320,400-408,442-507`). Stop clears the pending pulse (`:1182-1185`).
6. The native AppKit runner requires an actual dispatched menu action and the asserted-then-released frame journey (`tests/installed-macos-host/run-native-open-retry.sh:138-140`). A separate installed host-session test uses the generated Select guest and independent frame oracle (`LFHostInputTests.m:558-673,733-769,814-845`).
7. Regression routes connect API 8 NTSC/PAL, API 7 diagnostic, and fresh default-off package behavior to explicit refusal checks; details appear below.

There are no HTTP/API routes in this native SDK/player. The API coverage here is the public C API (`lf_get_profile`, `lf_set_input`, `lf_advance`) and its source and installed consumers.

## E2E Flow Status

| Flow | Status | Trace and evidence |
|---|---|---|
| API 7 NTSC public consumer to generated guest | **WIRED** | Header bit → advertised/validated adapter mask → Muhtari switch mapping → core advance → independent high/low/high oracle. Source consumer CTest and pinned direct-core gate are recorded passing in `03-02-SUMMARY.md` and `03-SELECT-GATE.md`. |
| Relocated installed consumer | **WIRED** | Consumer is built against moved installed artifacts; the exact Select marker is mandatory and recorded in the relocation report. The phase records the route passing. |
| AppKit Game menu to session pulse | **WIRED** | Installed product links the SDK package; real AppKit target/action queues a session pulse; native runner requires one asserted and following released frame, with paused direct dispatch rejected. The phase records `native_open_retry` passing. |
| Session pulse to generated guest | **WIRED** | The session test uses the generated guest and an independent pixel oracle for baseline/asserted/released frames, plus held-input stripping, coalescing, pause, zero-work, buffer failure, and stop cleanup. Recorded `host_input_session` evidence passed. |
| Unsupported profile/configuration behavior | **WIRED** | API 8 NTSC and PAL advertise masks without Select, reject it on loaded sessions, and preserve valid pending input; API 7 diagnostic rejects it and preserves input; a fresh default-off install omits Muhtari artifacts and reports the Muhtari profile unavailable. Recorded focused checks passed. |
| User guidance | **WIRED** | Player/SDK docs describe the menu, availability, profile scope, pulse, and generated-fixture limit; phase records the docs and SDK contract checks passing. |

The AppKit flow and independent guest-oracle flow both pass, and the source trace connects them through the same session/API/adapter chain. The native menu journey itself checks the sampled bit and completed frame, while the independent pixel oracle is asserted in the session and public-consumer tests. This split is an evidence-strength limitation, not a missing runtime call.

## API 8, PAL, Diagnostic, and Default-Off Refusals

- **API 8 NTSC:** `tests/installed-consumer/muhtari_snapshot.c:1698-1768` requires input mask `0xF1`, rejects the Select bit after a valid input, then verifies the prior input was sampled. `03-03-SUMMARY.md` records the API 8 profile route passing.
- **API 8 PAL:** `tests/installed-consumer/muhtari_pal.c:580-598` rejects Select and verifies continuation with the earlier valid input; the summary records the focused API 8 NTSC/PAL registration passing.
- **API 7 diagnostic:** `muhtari_session.c:536-575` loads the diagnostic configuration, accepts a valid button input, rejects Select, and checks the earlier input at the following advance.
- **PAL host UI:** the PAL product compiles out Select and its menu assertion requires the item to be absent (`LFHostApplication.m:2420-2428`); the recorded `host_pal_view` check passed.
- **Default-off:** `cmake/ExpectMuhtariPackage.cmake:114-149,173-193` configures a fresh build with Muhtari disabled, checks optional Muhtari artifacts are absent, then runs a downstream consumer that requires the profile-unavailable result. The phase records `muhtari_package_modes` passing.

## Findings

### Warnings

1. **Replacement race is guarded in code but not injected in a test.** Menu dispatch rechecks the current session and capability, and session stop clears pending Select. The exact interleaving between menu validation and session replacement is not driven by a test barrier. The phase UI review and verification both identify this evidence gap. A bounded replacement-between-validation-and-dispatch case would close it. **Requirements:** HOST-03, HOST-04, VERIFY-03.
2. **The real menu journey does not carry the independent pixel oracle in that same run.** The AppKit runner requires the action and sampled asserted/released frames; `host_input_session` and the source/relocated public consumers independently prove the guest effect. A future join of the AppKit action test to the generated guest oracle would make the complete UI-to-guest proof single-path. **Requirements:** HOST-03, HOST-04, VERIFY-02, VERIFY-03.
3. **Native presentation and assistive navigation are not captured.** Source and AppKit assertions establish item order, label, role, no shortcut, and enabled state, but no live visual capture or VoiceOver/keyboard-navigation smoke is recorded. The phase UI review labels both non-blocking. **Requirements:** HOST-03, VERIFY-03.

### Blockers

None. No missing export/import, uncalled menu/API path, orphaned required consumer, or broken supported-profile flow was found.

## Requirements Integration Map

| Requirement | Integration path | Status | Issue |
|---|---|---|---|
| INPUT-02 | Public header bit → profile/configuration mask → `lf_set_input` acceptance → source and relocated consumer | WIRED | — |
| ADAPT-01 | Accepted bit → `make_core_input` → Muhtari `MUHTARI_SWITCH_SELECT` → generated guest oracle | WIRED | — |
| HOST-03 | Installed SDK product → AppKit Game menu validation/action → ready session pulse; PAL product omits action | WIRED | W1 and W3 are behavioral-evidence suggestions. |
| HOST-04 | Menu/session request → synchronized pulse → successful advance consumes once; stop clears it | WIRED | W1 replacement interleaving is not directly injected. |
| VERIFY-02 | Direct pinned-core gate → source consumer → relocated installed consumer → independent guest oracle | WIRED | — |
| VERIFY-03 | Real AppKit target/action runner plus installed session lifecycle/oracle test | WIRED | W1-W3; menu-action and pixel-oracle assertions are separate runs. |
| REG-01 | API 8 NTSC/PAL, API 7 diagnostic, default-off package, and PAL host negative controls | WIRED | — |
| DOC-02 | SDK/player docs → contract/documentation checks → actual supported menu/profile behavior | WIRED | — |

**Requirements with no integration touchpoints:** None. All eight are assigned to Phase 3 only; no requirement crosses phase assignments in this single-phase milestone. DOC-02 is a documentation contract, linked to runtime scope by its contract checks and the menu/profile implementation.

## Audit Limits and Bookkeeping

No tests, builds, or app launches were run for this audit. Results above are those recorded in the phase summaries, direct-core gate, and verification report. `03-VERIFICATION.md` notes that workstream `STATE.md` still reports `executing` / `current_plan: 1` although all four plans are complete; this is phase-close bookkeeping and does not indicate a broken product connection.
