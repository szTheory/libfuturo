---
status: complete
phase: cgb-mbc5-battery-save-and-restart
source: [06-01-SUMMARY.md, 06-02-SUMMARY.md, 06-03-SUMMARY.md, 06-04-SUMMARY.md, 06-06-SUMMARY.md]
started: 2026-11-17T19:15:57Z
updated: 2026-11-17T19:16:20.013Z
---

## Current Test

[testing complete]

## Tests

### 1. Public CGB profile reports behavior revision 2 and admits the exact native MBC5 fixture.
expected: |
  Public CGB profile reports behavior revision 2 and admits the exact native MBC5 fixture.
result: pass
source: automated
coverage_id: D1
requirement: PROFILE-10
verification:
  - kind: integration
    ref: "gabbaboy_source_cgb_mbc5_preflight via focused CTest"
    status: pass

### 2. Caller-owned media copies/imports all 8,192 bytes under the distinct CGB identity with expected generation changes.
expected: |
  Caller-owned media copies/imports all 8,192 bytes under the distinct CGB identity with expected generation changes.
result: pass
source: automated
coverage_id: D2
requirement: MEDIA-05
verification:
  - kind: integration
    ref: "gabbaboy_source_cgb_mbc5_media via focused CTest"
    status: pass

### 3. A fresh process restores the literal checkpoint before advance and continues to the next literal checkpoint.
expected: |
  A fresh process restores the literal checkpoint before advance and continues to the next literal checkpoint.
result: pass
source: automated
coverage_id: D3
requirement: SAVE-07
verification:
  - kind: e2e
    ref: "gabbaboy_source_cgb_mbc5_save_restart via focused CTest"
    status: pass

### 4. The exact native CGB MBC5 cartridge is admitted while neighboring and compatibility-mode candidates are refused.
expected: |
  The exact native CGB MBC5 cartridge is admitted while neighboring and compatibility-mode candidates are refused.
result: pass
source: automated
coverage_id: D1
requirement: CONTENT-04
verification:
  - kind: integration
    ref: "gabbaboy_source_cgb_mbc5_admission and gabbaboy_source_cgb_mbc5_refusals"
    status: pass

### 5. Invalid media calls preserve the live guest, caller outputs, full media, and generation as specified.
expected: |
  Invalid media calls preserve the live guest, caller outputs, full media, and generation as specified.
result: pass
source: automated
coverage_id: D2
requirement: MEDIA-06
verification:
  - kind: integration
    ref: "gabbaboy_source_cgb_mbc5_refusals"
    status: pass

### 6. Hostile save records are rejected before import while the live guest and prior complete save remain usable.
expected: |
  Hostile save records are rejected before import while the live guest and prior complete save remain usable.
result: pass
source: automated
coverage_id: D3
requirement: SAVE-08
verification:
  - kind: integration
    ref: "gabbaboy_source_cgb_mbc5_save_envelope_refusals"
    status: pass

### 7. A fresh process restores the prior complete record after controlled pre-rename replacement failure.
expected: |
  A fresh process restores the prior complete record after controlled pre-rename replacement failure.
result: pass
source: automated
coverage_id: D4
requirement: SAVE-09
verification:
  - kind: e2e
    ref: "gabbaboy_source_cgb_mbc5_save_recovery"
    status: pass

### 8. Independent progress, tail, identity, and helper-failure controls reject bad expectations through ordinary failures.
expected: |
  Independent progress, tail, identity, and helper-failure controls reject bad expectations through ordinary failures.
result: pass
source: automated
coverage_id: D5
requirement: SAVE-08
verification:
  - kind: integration
    ref: "gabbaboy_source_cgb_mbc5_save_oracle_controls"
    status: pass

### 9. The relocated installed consumer passed all eight CGB MBC5 battery cases.
expected: |
  The relocated installed consumer passed all eight CGB MBC5 battery cases.
result: pass
source: automated
coverage_id: installed-cgb-mbc5
requirement: CONS-06
verification:
  - kind: integration
    ref: "build/gabbaboy/relocation-reports/libfuturo-gabbaboy-relocate.vdxVVNP7/installed-cgb-mbc5-preflight.report"
    status: pass
  - kind: e2e
    ref: "build/gabbaboy/relocation-reports/libfuturo-gabbaboy-relocate.vdxVVNP7/cgb-mbc5-installed.junit.xml"
    status: pass

### 10. The downstream child proved checkout and build reads unavailable under its per-process deny profile.
expected: |
  The downstream child proved checkout and build reads unavailable under its per-process deny profile.
result: pass
source: automated
coverage_id: installed-isolation
requirement: CONS-06
verification:
  - kind: integration
    ref: "/private/tmp/libfuturo-gabbaboy-relocate.vdxVVNP7/relocation-report.txt"
    status: pass

### 11. The canonical evidence controls accepted the valid schema and rejected malformed, stale, incomplete, and substituted evidence.
expected: |
  The canonical evidence controls accepted the valid schema and rejected malformed, stale, incomplete, and substituted evidence.
result: pass
source: automated
coverage_id: paired-evidence-controls
requirement: CHECK-02
verification:
  - kind: unit
    ref: "tests/gabbaboy_result_controls.cmake"
    status: pass

### 12. The evidence collector accepts CTest's dotted Passed rows and rejects Failed rows.
expected: |
  The evidence collector accepts CTest's dotted Passed rows and rejects Failed rows.
result: pass
source: automated
coverage_id: ctest-pass-row-parser
requirement: CHECK-02
verification:
  - kind: unit
    ref: "tests/installed-consumer/collect-gabbaboy-cgb-mbc5.sh --check-ctest-pass-parser"
    status: pass

### 13. Public support wording and its contract describe the exact native CGB MBC5 topology, host ownership, ordering, and limits.
expected: |
  Public support wording and its contract describe the exact native CGB MBC5 topology, host ownership, ordering, and limits.
result: pass
source: automated
coverage_id: bounded-support-contract
requirement: DOC-06
verification:
  - kind: unit
    ref: "cmake -DPROJECT_ROOT=. -P cmake/CheckContract.cmake"
    status: pass

### 14. Paired evidence controls reject malformed, missing, failed, substituted, stale, and evidence-free reports.
expected: |
  Paired evidence controls reject malformed, missing, failed, substituted, stale, and evidence-free reports.
result: pass
source: automated
coverage_id: evidence-controls
requirement: CHECK-02
verification:
  - kind: unit
    ref: "cmake -DPROJECT_ROOT=. -P tests/gabbaboy_result_controls.cmake"
    status: pass

### 15. Package-mode consumers stage the CGB fixture and oracle headers, and the current relocated macOS consumer passes.
expected: |
  Package-mode consumers stage the CGB fixture and oracle headers, and the current relocated macOS consumer passes.
result: pass
source: automated
coverage_id: package-mode-compatibility
requirement: COMPAT-06
verification:
  - kind: unit
    ref: "build/check/ctest-results.junit.xml#contract_traceability"
    status: pass
  - kind: integration
    ref: "build/check/relocation-reports/libfuturo-gabbaboy-relocate.BafUKIPD/installed-route.report"
    status: pass

### 16. Current-source installed CGB battery cases pass with actual per-process checkout/build denial and matching source/package identities.
expected: |
  Current-source installed CGB battery cases pass with actual per-process checkout/build denial and matching source/package identities.
result: pass
source: automated
coverage_id: current-installed-qualification
requirement: CONS-06
verification:
  - kind: integration
    ref: "build/check/source-route.report"
    status: pass
  - kind: integration
    ref: "build/check/relocation-reports/libfuturo-gabbaboy-relocate.BafUKIPD/installed-route.report"
    status: pass
  - kind: integration
    ref: "build/check/verification-identity.txt"
    status: pass

### 17. The sequential API 8 source and installed compatibility route passes on the same final source fingerprint.
expected: |
  The sequential API 8 source and installed compatibility route passes on the same final source fingerprint.
result: pass
source: automated
coverage_id: api8-compatibility
requirement: COMPAT-06
verification:
  - kind: integration
    ref: "build/muhtari-api8/evidence/api8-20261116T005540Z-6713/source-route.report"
    status: pass
  - kind: integration
    ref: "build/muhtari-api8/evidence/api8-20261116T005540Z-6713/installed-route.report"
    status: pass

### 18. The public source and relocated installed consumer pass current-source CGB save/restart and refusal qualification.
expected: |
  The public source and relocated installed consumer pass current-source CGB save/restart and refusal qualification.
result: pass
source: automated
coverage_id: D1
requirement: CONS-06
verification:
  - kind: integration
    ref: "bash scripts/check.sh; captured CGB source and installed reports plus required-results at build/gabbaboy/phase06-06-qualification-20261117T180131Z-0l1ndmx1/canonical-attempt-artifacts/build/check/ and canonical.log"
    status: pass

### 19. The same approved source passes Muhtari API 8 source and installed-consumer compatibility qualification.
expected: |
  The same approved source passes Muhtari API 8 source and installed-consumer compatibility qualification.
result: pass
source: automated
coverage_id: D2
requirement: COMPAT-06
verification:
  - kind: integration
    ref: "bash scripts/check-muhtari-api8.sh; captured source-route.report, installed-route.report, required-results.tsv, and api8.log under build/gabbaboy/phase06-06-qualification-20261117T180131Z-0l1ndmx1/api8-attempt-20261117T182127Z-26caef1d/"
    status: pass

## Summary

total: 19
passed: 19
issues: 0
pending: 0
skipped: 0
blocked: 0

## Gaps

None.

## Verification Note

The supported Phase 06 verifier passed all 5 roadmap truths and all 11 requirements on the corrected current-source evidence. Both one-attempt qualification routes were already completed and preserved under Plan 06-06; this UAT record adds no route or test execution. Plan 06-05 remains an incomplete historical attempt as documented in its qualification record.

