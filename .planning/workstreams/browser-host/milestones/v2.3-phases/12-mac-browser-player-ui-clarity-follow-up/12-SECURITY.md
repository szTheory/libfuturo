---
phase: 12-mac-browser-player-ui-clarity-follow-up
audited: 2026-11-22
status: secured
asvs_level: 1
threats_total: 3
threats_closed: 3
threats_open: 0
accepted_risks: 1
block_on: high
---

# Phase 12 Security Review

**Verdict:** `SECURED` — all three declared threat entries are resolved at ASVS L1. The two mitigated threats are present in source and supported by the current local qualification evidence. One low-risk package-manager threat is explicitly accepted because this phase adds no dependencies or package-manager installation. No unregistered threat flags were reported.

| Threat | Severity | Disposition | Result and evidence |
|---|---|---|---|
| T-12-01 — Picker information disclosure | Medium | Mitigate | Fixed profile and recovery messages do not contain selected-file names or paths. The running screenshot guard rejects any crop intersecting the native picker before capture. The qualification report records picker exclusion, zero storage calls, and network requests limited to fixed assets. [Profile hint](../../../../../../examples/web-player/index.html) · [Recovery copy](../../../../../../examples/web-player/player.mjs) · [Crop guard](../../../../../../tests/browser/mac-player.mjs) · [Privacy assertion](../../../../../../tests/browser/mac-player.mjs) |
| T-12-02 — Evidence tampering or misattribution | Medium | Mitigate | The validator binds source, build, and served assets. Each route uses a unique output directory and temporary browser profile. The running PNG digest is recorded with the report and the wrapper preserves the fixed filename. The auditor independently rehashed the build report and all four PNGs; their hashes match the report, and the qualification validator passed. [Validator](../../../../../../tests/browser/mac-player-evidence.mjs) · [Run output](../../../../../../scripts/check-browser-macos-player.sh) · [Browser profile](../../../../../../tests/browser/mac-player.mjs) · [Evidence preservation](../../../../../../scripts/check-browser-host-worktree.sh) |
| T-12-SC — Package-manager installation | Low | Accept | The phase introduces no dependencies or package-manager installation and reuses digest-pinned SDK and Chrome inputs. This accepted risk is scoped to Phase 12. [Plan acceptance](12-01-PLAN.md) · [Pinned inputs](../../../../../../scripts/check-browser-macos-player.sh) |

The failed full project suite and canonical route hash assertion are recorded in [phase validation](12-VALIDATION.md). They are verification failures, not evidence of an open threat in this register. This review does not establish hosted qualification, system-Keychain isolation, or broader platform compatibility.
