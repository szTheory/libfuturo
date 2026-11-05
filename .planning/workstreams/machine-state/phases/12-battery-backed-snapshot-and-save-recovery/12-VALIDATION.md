---
phase: "12"
slug: "battery-backed-snapshot-and-save-recovery"
status: draft
nyquist_compliant: false
wave_0_complete: false
created: "2026-11-05"
---

# Phase 12 — Validation Strategy

> Draft validation contract for the exact local macOS arm64 battery-backed snapshot route.

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | C17, CMake, CTest |
| **Config files** | `CMakeLists.txt`, `tests/installed-consumer/CMakeLists.txt` |
| **Focused source command** | `cmake --build build/check --target nesturbator_session && ctest --test-dir build/check --output-on-failure --no-tests=error -R '^nesturbator_snapshot_replay$'` — existing entry point requires the battery assertions until dedicated gates replace those calls |
| **Focused installed-consumer command** | `./tests/installed-consumer/relocate-consumer.sh --save-restart` — existing isolated moved-package route; creates fresh artifacts/report and cleans its scratch consumer |
| **Focused contract command** | `ctest --test-dir build/check --output-on-failure --no-tests=error -R '^contract_traceability$'` |
| **Focused evidence-control command** | `ctest --test-dir build/check --output-on-failure --no-tests=error -R '^required_result_controls$'` — existing validator controls, also available through the `required_result_controls` build target |
| **Full suite command** | `./scripts/check.sh` |
| **Measured runtime** | Phase 11 CTest baseline: 129.22 seconds. Phase 12 full-route runtime is not yet measured. |

---

## Sampling Rate

- **First end-to-end tracer (12-01.1):** Run `./scripts/check.sh` to establish the production-quality source and relocated installed battery path.
- **Intermediate consumer expansions (12-01.2, 12-02.1, 12-02.2):** Rebuild `nesturbator_session`, run the existing exact `nesturbator_snapshot_replay` CTest with missing-test rejection, then run the existing `--save-restart` relocation command. Both legacy snapshot entry points require the new battery assertions/controls before success; fresh moved artifacts preserve the installed boundary.
- **Contract/document tasks (12-03.1–2):** Run only `contract_traceability` and perform the task's specified consistency review. This CTest reads current source/document/checker files directly; comment/document changes do not need a build. Final source/install acceptance still follows in 12-04.
- **Dedicated registration/report task (12-04.1):** Rebuild `nesturbator_session` to regenerate CMake registrations, run each new battery CTest by its exact name with missing-test rejection, then run the existing `--save-restart` relocation. Those new test names are introduced by this task, not assumed present at the planning baseline.
- **Evidence integration (12-04.2):** While editing validator mutations, use the existing `required_result_controls` CTest or build target for focused feedback; after final task edits run `./scripts/check.sh` to verify the full required inventories and identity-bound report aggregation.
- **Final evidence (12-04.3):** Run `./scripts/check.sh` after removing only duplicate invocations and after all implementation changes. No earlier focused check or report replaces this final canonical gate.
- **Cost and feedback latency:** Three task gates use the full canonical route, reduced from nine planned full runs; this is a command-count reduction, not a measured runtime claim. Phase 11 CTest baseline was 129.22 seconds; Phase 12 focused, relocation and full-route durations remain unmeasured. Record actual timings during execution, use bounded CTest/child processes, and preserve required refusal/oracle/identity controls.

---

## Requirement Verification Map

| Requirement | Observable behavior and oracle | Test type | Automated command | Coverage status |
|-------------|--------------------------------|-----------|-------------------|-----------------|
| SNAP-06 / SNAP-07 | Public consumer captures and restores the generated battery-backed MMC1 fixture in the same process, instance, and successful-load session; literal continuation, video, audio, and complete battery bytes match. | Source and relocated installed consumers | `./scripts/check.sh` | Pending plan and implementation |
| SNAP-08 | Malformed, truncated, and incompatible snapshots are refused; continuation, complete battery bytes, generation, and exact host acknowledgment remain unchanged. | Source and relocated installed consumers; required-result negative controls | `./scripts/check.sh` | Pending plan and implementation |
| SAVE-07 | Changed restore reports the accepted profile-specific generation delta and `lf_copy_media` returns the exact restored battery span. | Public consumer assertion | `./scripts/check.sh` | Pending plan and implementation |
| SAVE-08 | A pre-rename staging failure preserves the previously selected payload and acknowledgment; successful replacement reopens a distinct restored payload. | Host save transaction integration | `./scripts/check.sh` | Pending plan and implementation |
| QUAL-01 | Source and relocated installed consumers bind results to the exact core release/source, profile/configuration, fixture, macOS arm64 target, and installed artifacts; wrong oracle, identity mismatch, or missing/failed evidence rejects qualification. | CTest, relocation report, required-result controls | `./scripts/check.sh` | Pending plan and implementation |
| DOC-01 | Public declaration, shared contract, Nesturbator profile, and traceability checks agree on battery restore effects, host acknowledgment, and same-session limits. | Contract traceability | `./scripts/check.sh` | Pending plan and implementation |

## Plan-Task Verification Map

Task IDs use plan number plus the task's one-based position. Commands are copied from the finalized task verify blocks; each task's `<fails_when>` defines its concrete rejection signal. Existing command/configuration files are present; battery behavior and dedicated battery registrations remain pending implementation. Source and installed consumer evidence remain required for qualification.

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 12-01.1 | 12-01 | 1 | SNAP-06, SNAP-07, SAVE-07, SAVE-08, QUAL-01 | T-12-01–03 | Joint machine/media restore; readback before acknowledgment; both consumer boundaries | Tracer integration | `./scripts/check.sh` | Yes | Pending implementation; neither consumer may omit battery assertions |
| 12-01.2 | 12-01 | 1 | SAVE-07, SAVE-08 | T-12-02–03 | Identical restore preserves generation; failed staging preserves selected file/ack | Focused source + relocation | `cmake --build build/check --target nesturbator_session && ctest --test-dir build/check --output-on-failure --no-tests=error -R '^nesturbator_snapshot_replay$' && ./tests/installed-consumer/relocate-consumer.sh --save-restart` | Yes | Pending; wrong generation/file/ack or missing prefix failure rejects |
| 12-02.1 | 12-02 | 2 | SNAP-08, SAVE-07, SAVE-08 | T-12-04 | Refusal preserves literal continuation, complete media/generation, selected file and ack | Focused source + relocation | `cmake --build build/check --target nesturbator_session && ctest --test-dir build/check --output-on-failure --no-tests=error -R '^nesturbator_snapshot_replay$' && ./tests/installed-consumer/relocate-consumer.sh --save-restart` | Yes | Pending; wrong refusal/native-attempt count or any preserved-state difference rejects |
| 12-02.2 | 12-02 | 2 | SNAP-07, SNAP-08, QUAL-01 | T-12-05–06 | Foreign identity reaches native refusal; four false literals fail actual assertions | Focused source + relocation controls | `cmake --build build/check --target nesturbator_session && ctest --test-dir build/check --output-on-failure --no-tests=error -R '^nesturbator_snapshot_replay$' && ./tests/installed-consumer/relocate-consumer.sh --save-restart` | Yes | Pending; wrong identity/media, mutation, or wrong-oracle success/setup-only failure rejects |
| 12-03.1 | 12-03 | 3 | DOC-01, SNAP-06, SNAP-07, SAVE-07, SAVE-08 | T-12-07 | General generation semantics, profile-only exact delta, host acknowledgment and scope limits | Contract traceability + consistency review | `ctest --test-dir build/check --output-on-failure --no-tests=error -R '^contract_traceability$'` | Yes | Pending; traceability failure or contradictory public obligations rejects |
| 12-03.2 | 12-03 | 3 | DOC-01, SNAP-07, SAVE-08 | T-12-07–08 | Independent lawful oracle provenance maps to both real consumer assertions | Contract traceability + oracle review | `ctest --test-dir build/check --output-on-failure --no-tests=error -R '^contract_traceability$'` | Yes | Pending; missing mappings or documented/oracle sequence difference rejects |
| 12-04.1 | 12-04 | 4 | SNAP-06, SNAP-07, SNAP-08, SAVE-07, SAVE-08, QUAL-01 | T-12-09, T-12-11 | Dedicated bounded source/installed results bind moved artifacts and isolation | Focused registrations + relocation | `cmake --build build/check --target nesturbator_session && ctest --test-dir build/check --output-on-failure --no-tests=error -R '^nesturbator_battery_snapshot_recovery$' && ctest --test-dir build/check --output-on-failure --no-tests=error -R '^nesturbator_battery_snapshot_oracle_control$' && ./tests/installed-consumer/relocate-consumer.sh --save-restart` | Existing files; battery registrations created by task | Pending; missing CTest/marker/isolation/identity fields or failed/timed-out child rejects |
| 12-04.2 | 12-04 | 4 | SNAP-06, SNAP-07, SNAP-08, SAVE-07, SAVE-08, QUAL-01, DOC-01 | T-12-09–11 | Complete identity-bound proof required; missing/wrong/failed/duplicate evidence fails closed | Canonical evidence integration + negative controls | `./scripts/check.sh` | Yes | Pending; accepted mutation, rejected complete proof, missing row or identity/contract mismatch rejects |
| 12-04.3 | 12-04 | 4 | SNAP-06, SNAP-07, SNAP-08, SAVE-07, SAVE-08, QUAL-01, DOC-01 | T-12-09–11 | Final mandatory battery and battery-free proof survives duplicate-call removal | Final canonical acceptance | `./scripts/check.sh` | Yes | Pending; missing/failing dedicated or legacy proof, or incomplete installed report rejects |

---

## Wave 0 Requirements

- [ ] Add the battery-backed same-session snapshot and save-recovery journey to both public consumers.
- [ ] Add independent literal progress, video, audio, and complete media expectations for the generated battery fixture.
- [ ] Extend required result rows, relocation evidence, exact-identity validation, and wrong-oracle / identity-mismatch / missing-proof controls.
- [ ] Extend contract traceability checks for shared media semantics and the Nesturbator-specific generation effect.

---

## Manual-Only Verifications

None. All behavior in the accepted local macOS arm64 scope is agent-verifiable. Other platforms, hosted CI, hardware, and release/publication work are outside this phase.

---

## Validation Sign-Off

- [ ] All finalized tasks have an `<automated>` verify command and observable failure condition.
- [ ] Every plan wave has automated verification.
- [ ] Wave 0 covers the required consumer harness and evidence controls.
- [ ] No watch-mode flags are used.
- [ ] `nyquist_compliant: true` is set only after the final implementation checks pass.

**Approval:** pending implementation and final validation
