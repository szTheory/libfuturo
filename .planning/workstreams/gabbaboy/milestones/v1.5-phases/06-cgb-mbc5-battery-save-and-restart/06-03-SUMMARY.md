---
phase: 06-cgb-mbc5-battery-save-and-restart
plan: "03"
subsystem: installed-consumer
tags: [gabbaboy, cgb, mbc5, relocation, evidence, ctest]
requires:
  - phase: 06-02
    provides: CGB MBC5 refusal, hostile-record, restart, and recovery drivers
provides:
  - Focused installed CGB MBC5 consumer qualification under checkout/build denial
  - Exact installed artifact, fixture, process, and CTest evidence
  - Paired evidence validator and controls for the expanded 27-test installed inventory
  - Recoverable CGB test evidence collection and a regression control for CTest's padded pass rows
affects: [06-04, gabbaboy-installed-consumer, gabbaboy-qualification]
requirements-completed: [CONS-06, CHECK-02, SAVE-07, SAVE-08, SAVE-09]
coverage:
  - id: installed-cgb-mbc5
    description: The relocated installed consumer passed all eight CGB MBC5 battery cases.
    requirement: CONS-06
    verification:
      - kind: integration
        ref: build/gabbaboy/relocation-reports/libfuturo-gabbaboy-relocate.vdxVVNP7/installed-cgb-mbc5-preflight.report
        status: pass
      - kind: e2e
        ref: build/gabbaboy/relocation-reports/libfuturo-gabbaboy-relocate.vdxVVNP7/cgb-mbc5-installed.junit.xml
        status: pass
    human_judgment: false
  - id: installed-isolation
    description: The downstream child proved checkout and build reads unavailable under its per-process deny profile.
    requirement: CONS-06
    verification:
      - kind: integration
        ref: /private/tmp/libfuturo-gabbaboy-relocate.vdxVVNP7/relocation-report.txt
        status: pass
    human_judgment: false
  - id: paired-evidence-controls
    description: The canonical evidence controls accepted the valid schema and rejected malformed, stale, incomplete, and substituted evidence.
    requirement: CHECK-02
    verification:
      - kind: unit
        ref: tests/gabbaboy_result_controls.cmake
        status: pass
    human_judgment: false
  - id: ctest-pass-row-parser
    description: The evidence collector accepts CTest's dotted Passed rows and rejects Failed rows.
    requirement: CHECK-02
    verification:
      - kind: unit
        ref: tests/installed-consumer/collect-gabbaboy-cgb-mbc5.sh --check-ctest-pass-parser
        status: pass
    human_judgment: false
actuals:
  tasks: 2
  commits: 0
  source_commit: 74afa7daa9b46fd1b8b9729b0925c0e1f30f00e5
  tested_source_worktree_fingerprint: ee7e9dd1d7eb6a4bf52652c1c1db7eb5263661e779ace32ddb3cdf004f41bec9
  current_source_worktree_fingerprint_after_collector_fix: e5a89efb359bcbafad8327fae0af7c3355c4bcea5d9b1b7669d72f06e5cb407f
status: complete
completed: 2026-11-15
---

# Phase 06 Plan 03: Installed CGB MBC5 Qualification

The relocated installed GabbaBoy consumer passed all eight focused CGB MBC5 battery cases on macOS arm64. Checkout and build reads were denied to the downstream child, and the retained evidence binds the run to its package, executable, fixture, oracle, process facts, source commit, and tested worktree fingerprint.

## Checks

| Check | Result |
| --- | --- |
| Installed CGB MBC5 CTests | 8/8 passed in the retained native run; the JUnit report records eight cases with zero failures or skips. |
| Installed-object preflight and package resolution | Passed before the installed consumer cases ran. |
| Per-process checkout/build denial | Passed; actual child reads were unavailable and no live permissions changed. |
| `cmake -DPROJECT_ROOT=. -P tests/gabbaboy_result_controls.cmake` | Passed, including the CTest pass-row parser control and hostile evidence mutations. |
| Shell syntax and scoped `git diff --check` | Passed. |

The first wrapper attempt reported failure after CTest because its matcher expected `Passed` immediately after the test name, while CTest prints dotted padding. Inspection of the retained CTest log and JUnit confirmed the eight cases had passed. The matcher now covers the actual CTest format, a positive/negative parser control guards it, and the collector finalized the report from the retained run. The native CTests were not rerun after this reporting-only repair.

## Evidence and limits

- Focused report: `build/gabbaboy/relocation-reports/libfuturo-gabbaboy-relocate.vdxVVNP7/installed-cgb-mbc5-preflight.report` (SHA-256 `2d4e8015fb8ecc4b2df90f7c9db9fd8a0a96b31d3797dcaee997eddb953b545a`).
- Installed CTest log, JUnit, inventory, process facts, package resolution, consumer executable, archives, and generated fixture are beside that report.
- The tested source identity is commit `74afa7daa9b46fd1b8b9729b0925c0e1f30f00e5`, fingerprint `sha256:ee7e9dd1d7eb6a4bf52652c1c1db7eb5263661e779ace32ddb3cdf004f41bec9`. The current worktree fingerprint changed to `sha256:e5a89efb359bcbafad8327fae0af7c3355c4bcea5d9b1b7669d72f06e5cb407f` because of the collector and parser-control repair; final qualification must use the final source identity.
- The 8 focused source CGB MBC5 tests and source preflight had already passed earlier in Plan 06-03. The canonical `scripts/check.sh` route, API 8 route, and Plan 06-04 review/final qualification remain unrun.

The shared worktree remains dirty and uncommitted. No unrelated changes were cleaned or reset.

## Next work

Plan 06-04 owns the Plans 01–03 code/security review, exact-scope support wording, and final current-source qualification after its cheap preflights.
