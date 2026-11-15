---
status: complete
phase: 04-dmg-mbc5-battery-save-consumer-proof
source: 04-01-SUMMARY.md, 04-02-SUMMARY.md, 04-03-SUMMARY.md, 04-04-SUMMARY.md
started: 2026-11-15T01:50:18Z
updated: 2026-11-15T01:50:51.127Z
---

## Current Test

[testing complete]

## Tests

### 1. MBC5 profile and public contract (04-01 D1)
expected: Existing DMG profile reports MBC5 media capability, behavior revision 3, API revision 1, and content-selected extent; public guidance records ownership and the unchanged API/ABI.
result: pass
source: automated
coverage_id: 04-01-D1

### 2. MBC5 cartridge admission (04-01 D2)
expected: Only the generated 32 KiB MBC5 type $1B / 8 KiB RAM cartridge is admitted, and rejected candidates preserve the active guest.
result: pass
source: automated
coverage_id: 04-01-D2

### 3. MBC5 public media transfer (04-01 D3)
expected: Public copy/import carries the complete 8,192-byte MBC5 media span with mapper identity and load-relative generation.
result: pass
source: automated
coverage_id: 04-01-D3

### 4. MBC5 refusal preservation (04-01 D4)
expected: Capacity and import refusals preserve live media, guest continuation, and caller outputs.
result: pass
source: automated
coverage_id: 04-01-D4

### 5. MBC5 save and fresh-process restore (04-02 D1)
expected: A fresh source consumer validates and imports the exact MBC5 checkpoint before positive guest work, then reaches a second independent full-span literal.
result: pass
source: automated
coverage_id: 04-02-D1

### 6. MBC5 malformed-save refusals (04-02 D2)
expected: Malformed and mismatched records, including an actual 8,401-byte file, preserve the prior envelope, host acknowledgment, full live media, and continuation.
result: pass
source: automated
coverage_id: 04-02-D2

### 7. MBC5 orderly replacement recovery (04-02 D3)
expected: A controlled pre-rename staging failure preserves the previous complete record and acknowledgment; a fresh process restores and continues it.
result: pass
source: automated
coverage_id: 04-02-D3

### 8. Relocated installed MBC5 consumer (04-03 D1)
expected: Relocated installed MBC5 save behavior uses moved artifacts with checkout/build reads denied.
result: pass
source: automated
coverage_id: 04-03-D1

### 9. MBC5 evidence fail-closed controls (04-03 D2)
expected: Required MBC5 evidence and producer inventory fail closed on missing or mismatched rows.
result: pass
source: automated
coverage_id: 04-03-D2

### 10. Canonical and installed MBC5 route compatibility (04-04 D1)
expected: Source and relocated installed MBC5 save routes pass on exact committed source.
result: pass
source: automated
coverage_id: 04-04-D1

### 11. Muhtari API 8 NTSC/PAL compatibility (04-04 D2)
expected: API 8 NTSC/PAL compatibility passes after the canonical MBC5 route.
result: pass
source: automated
coverage_id: 04-04-D2

### 12. Documentation and evidence consistency (04-04 D3)
expected: Public support claims and result evidence validation match the selected fixture and limits.
result: pass
source: automated
coverage_id: 04-04-D3

### 13. Evidence-led CI scope (04-04 D4)
expected: No CI topology change is made without a measured benefit.
result: pass
source: automated
coverage_id: 04-04-D4

## Summary

total: 13
passed: 13
issues: 0
pending: 0
skipped: 0
blocked: 0

## Gaps

None. All listed outcomes have passing automated coverage recorded in the plan summaries.
