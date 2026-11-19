# Phase 3: A78 Console Select - Pattern Map

**Mapped:** 2026-11-19  
**Files analyzed:** 16 candidate files  
**Analogs found:** 15 / 16

## File Classification

| New/Modified File | Role | Data Flow | Closest Analog | Match Quality |
|-------------------|------|-----------|----------------|---------------|
| `tests/installed-consumer/muhtari_select_probe.c` (candidate) | test/utility | direct core input → guest frame → oracle | `tests/installed-consumer/muhtari_session.c` | role-match; direct core probe has no current analog |
| `tests/installed-consumer/muhtari_select_fixture.h` (candidate) | test/utility | generated guest code → rendered signal | `tests/installed-consumer/muhtari_two_button_fixture.h` | near-exact |
| `tests/installed-consumer/muhtari_select_oracle.h` (candidate) | test/utility | frame output → literal expected-value comparison | `tests/installed-consumer/muhtari_oracle.h` | near-exact |
| `CMakeLists.txt` | config/test | target and CTest registration | API 7 `muhtari_session` target block | exact |
| `include/libfuturo/libfuturo.h` | public contract | logical input bit declaration | existing `LF_MUHTARI_NTSC_V1_INPUT_CONSOLE_RESET` | exact |
| `src/muhtari_adapter.c` | adapter/transform | logical mask → Muhtari switch value | `make_core_input` Reset mapping | exact |
| `tests/installed-consumer/muhtari_session.c` | test/consumer | installed API input → guest frame → oracle | current `muhtari_session` scenario flow | exact |
| `tests/installed-consumer/CMakeLists.txt` | config/test | installed package → executable → CTest | API 7 installed consumer block | exact |
| `tests/installed-consumer/relocate-consumer.sh` | test/packaging | installed package copied to relocated consumer → run/report | Muhtari fixture copy and marker checks | exact |
| `cmake/ExpectMuhtariOracleFailure.cmake` (or a focused new script) | test/utility | positive run + deliberate mismatch modes | `muhtari_oracle_negative_control` | exact |
| `src/macos-host/LFHost.h` | host contract | AppKit command → session command | `queueConsoleResetPulse` | exact |
| `src/macos-host/LFHostSession.m` | service/state | pending pulse → sampled input → serialized advance → consume/retain | Reset pulse and `advanceOne` | exact, with coalescing requirement to preserve |
| `src/macos-host/LFHostApplication.m` | UI/controller | Game menu target/action → availability validation → session queue | Reset menu creation, validation, and test verifier | exact |
| `tests/installed-macos-host/LFHostTests.m` | test | session event/input trace → assertions | existing host session and input coverage | exact |
| `tests/installed-macos-host/LFHostTimingTests.m` | test | controlled scheduler/core outcomes → pulse assertions | existing scheduler barrier and failure tests | exact |
| `tests/installed-macos-host/CMakeLists.txt` | config/test | host test target → CTest with result marker | `host_input_session` registration | exact |
| `docs/native-macos-host.md` | user documentation | control instruction → availability/profile limit | existing Game > Reset and Pause documentation | exact |

The direct-core probe is the only candidate without a same-role analog. Keep it test-only and link it to the exact existing `muhtari::muhtari` dependency; it must prove the oracle before any public API changes.

## Pattern Assignments

### Generated fixture and independent Select oracle

**Analog:** `tests/installed-consumer/muhtari_two_button_fixture.h` (tracked)

The fixture is a project-owned 16 KiB linear ROM with a generated 6502 byte program. It sets A78 input-control and controller-mode registers, reads the guest input pins, and writes an observable background color. Its fixture program is an array of literal opcodes, and `lf_build_muhtari_two_button_fixture` creates the header, fills unused ROM with NOPs, inserts the program, and writes reset vectors. Keep the new Select diagnostic similarly small and project-owned. Read SWCHB D1, select a distinct literal output for released versus asserted, and leave expected values in a separate oracle header.

**Analog:** `tests/installed-consumer/muhtari_oracle.h` (tracked)

The current oracle defines explicit first/steady interval lengths, literal expected indexed colors and PCM digests, then checks complete frames and guard bytes. For Select, reuse the literal full-frame indexed comparison style, but keep it narrowly scoped to the guest's released/asserted/released marker. Do not derive expected values from the fixture builder or the submitted logical bit.

### API declaration and adapter mapping

**Files:** `include/libfuturo/libfuturo.h`, `src/muhtari_adapter.c`  
**Analog:** the existing API 7 Reset bit and mapping.

`src/muhtari_adapter.c:715-718`:

```c
#if LF_MUHTARI_API_REVISION == 7
  if ((buttons & LF_MUHTARI_NTSC_V1_INPUT_CONSOLE_RESET) != 0U) {
    input.switches |= MUHTARI_SWITCH_RESET;
  }
#endif
```

Add the Select bit adjacent to Reset in the public header and map it beside this switch conversion. `src/muhtari_adapter.c:34-38` currently distinguishes the API 8 mask, the normal API 7 mask, and diagnostic mask; `fill_profile` and `lf_muhtari_set_input` both select masks. Make both advertisement and acceptance profile/configuration-aware so the shared API 7 mask does not expose Select on PAL or the diagnostic configuration. Preserve the existing `lf_input` layout.

### Native menu and session pulse

**Files:** `src/macos-host/LFHost.h`, `LFHostSession.m`, `LFHostApplication.m`  
**Analog:** existing Reset command path.

`LFHostApplication.m:1435-1442` creates the Game > Reset item with a target/action and Command-R. `:1713-1740` centralizes command validation, and `:1977-1982` checks availability before queueing the pulse. The Select item should use the same path but no key equivalent; its validator must also require an active, advancing, unpaused supported session.

`LFHostSession.m:364-369` queues Reset and `:399-425` samples it with held input before `lf_set_input` / `lf_advance`, then consumes it after an `LF_OK` advance. Put Select ownership and consumption at this same serialized boundary. The existing generation counter can create another pending generation when an action arrives during the current advance; the locked Select contract requires repeated activations while a pulse is pending to coalesce, so use or adapt the state model and add a barrier-driven regression proving a repeat cannot extend the pulse.

`LFHostApplication.m:2111-2150` verifies the actual Game menu item, action, target, and shortcut. Add symmetric assertions for Select: correct title/action/target, empty key equivalent, enabled state under readiness, and disabled state while paused or unavailable.

### Consumer, negative-control, and relocation routes

**Files:** `CMakeLists.txt`, `tests/installed-consumer/CMakeLists.txt`, `cmake/ExpectMuhtariOracleFailure.cmake`, `tests/installed-consumer/relocate-consumer.sh`  
**Analogs:** current API 7 Muhtari consumer and oracle control.

`CMakeLists.txt:1560-1597` registers the source `muhtari_session`, load/frame checks, and an oracle negative control. `tests/installed-consumer/CMakeLists.txt:823-863` configures the same consumer against the installed package and its exact source identity. Add the generated fixture/oracle inputs to these target source lists and register explicit results for the Select sequence and both controls.

`tests/installed-consumer/relocate-consumer.sh:398-403` copies Muhtari consumer sources into the relocated downstream project. Its markers at `:643` and `:1191` demonstrate that the source identity and expected-negative result are asserted. Copy the Select sources, require their exact positive and control markers, and retain the no-sanitizer installed link check.

### Native host tests and user guidance

**Files:** `tests/installed-macos-host/LFHostTests.m`, `LFHostTimingTests.m`, `tests/installed-macos-host/CMakeLists.txt`, `docs/native-macos-host.md`  
**Analogs:** existing `host_input_session`, Reset menu/session, and Game menu help.

`tests/installed-macos-host/CMakeLists.txt:612-618` registers the focused host input/session test with a specific result marker and timeout. Add the menu/session assertions to existing targets where boundaries stay clear; add a new CTest only if it exercises a distinct AppKit action or scheduler condition. Test successful one-advance assertion/release, preservation across recoverable/non-advancing work, terminal/session-replacement clearing, repeated-activation coalescing, and disabled menu states. Update the player guide next to existing Reset/Pause instructions, stating NTSC-only availability and generated-fixture evidence limits.

## Shared Patterns

### Profile-scoped validation

**Source:** `src/muhtari_adapter.c:350-359, 648-660`  
**Apply to:** profile metadata, `lf_set_input`, API 7 consumer profile expectations.

Keep reported input support and accepted input consistent. A bit must be both advertised and accepted only for normal `muhtari-ntsc-v1`; tests should attempt it through unsupported configurations and APIs and confirm refusal.

### Serialized session input

**Source:** `src/macos-host/LFHostSession.m:399-425`  
**Apply to:** all menu-originated guest inputs.

Sample queued/held input inside the serialized advance path, immediately before public `lf_set_input` and `lf_advance`. Do not invoke the core from the AppKit action handler.

### Required consumer markers

**Source:** `CMakeLists.txt:1560-1597` and `tests/installed-consumer/relocate-consumer.sh:643,1191`  
**Apply to:** new direct probe and source/installed Select cases.

Use exact machine-readable pass markers. Negative controls pass only when they demonstrate the intended ordinary mismatch; they must not be turned into a generic expected-failure test that could hide a crash or setup error.

## No Analog Found

| File | Role | Data Flow | Reason |
|------|------|-----------|--------|
| `tests/installed-consumer/muhtari_select_probe.c` | test/utility | direct Muhtari core input → guest frame → oracle | Existing Muhtari guest tests exercise the public LibFuturo API. A direct-core pre-exposure timing probe is new and should remain a small test-only adapter. |

## Metadata

**Analog search scope:** `include/libfuturo`, `src/muhtari_adapter.c`, `src/macos-host`, `tests/installed-consumer`, `tests/installed-macos-host`, `cmake`, `scripts/check-macos-player.sh`, and `docs/native-macos-host.md`.  
**Pattern extraction date:** 2026-11-19

