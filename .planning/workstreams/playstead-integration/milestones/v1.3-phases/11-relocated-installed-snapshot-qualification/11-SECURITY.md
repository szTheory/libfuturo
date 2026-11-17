# Phase 11 Security Review

**Status: passed for the selected local SDK route.** Review found no open
security findings. The exact-source Gabbaboy source and relocated installed
routes passed on the matching commit and worktree fingerprint; all phase
threats are mitigated within the stated scope.

## Evidence reviewed

- The exact-source installed report is
  `build/check/relocation-reports/libfuturo-gabbaboy-relocate.RHnBtrYN/installed-route.report`;
  SHA-256 `1b720c0761ba8377d64ab0f076c000cec548509186adf78c6e38825d95c272ef`.
  It records 33 passing installed cases and outside-readable / child-denied
  probes for checkout, build, and original staging, bound to commit
  `48006ffc7f894d433a8b6ef4d735463456deaaf7` and fingerprint
  `sha256:cd824cd3f5726965e5fe27633ace3bbfa9b3296749020b2da078370bbeba30fa`.
- The current source and installed report generators now emit
  `dmg_api_revision=1` and `dmg_behavior_revision=4`. The installed validator
  requires those exact fields. The positive report factory and stale-revision
  mutation exercise rejection of behavior revision 3.
- The exact-source report has DMG API/behavior revisions 1/4 and its 33-case
  JUnit and inventory each show all cases passing with zero skips.
- `bash scripts/check-gabbaboy-snapshot.sh --fresh-process` passed source
  50/50, default-off 1/1, API 8 regression 9/9, and fresh-process 10/10.
- `./scripts/check.sh` passed configure/build, CTest 82/82, and
  required-results 95/95, including all three relocated consumers.
- The focused `gabbaboy_result_controls` and `contract_traceability` CTests
  passed 2/2 after the report-generator and public-document corrections.
- Public guidance identifies the qualified revision-1/4 route, its exact
  evidence and adoption limits. It retains the trusted in-process core model
  and distinguishes OS test-path denial from sandboxing.

## Threat dispositions

| Threat | Severity | Status | Evidence and disposition |
|---|---:|---|---|
| T-11-01 — Package lookup and three-path child policy | High | Mitigated | The exact-source installed report binds the moved package; outside-policy reads pass and child reads are denied for checkout, build, and staging. |
| T-11-02 — Installed report and results validator | High | Mitigated | The validator binds installed result rows and artifact identities. Focused mutation controls pass, including stale behavior revision; the source/installed generators and contract check require tuple 1/4. |
| T-11-03 — Snapshot/save scratch and report disclosure | Medium | Mitigated | Durable report fields contain metadata, identities, result markers, and digests, not snapshot/save payload bytes. Generated payload scratch remains build-local; do not copy it into tracked evidence. |
| T-11-04 — Child supervisors and relocation wrapper availability | Medium | Mitigated | The reviewed route uses bounded child, CTest, and outer-process execution and reports timeout/cancellation outcomes. The current route records successful completion without timeout. No broader runtime guarantee follows. |
| T-11-05 — Contract/profile/support scope tampering | Medium | Mitigated | Public docs name the exact qualified tuple, ownership, evidence, and claim limits. `contract_traceability` passed after these edits. |
| T-11-06 — Final qualification evidence identity | High | Mitigated | The source and installed reports bind the same exact commit, worktree fingerprint, build ID, pinned core, fixture, target, and current 1/4 revisions; retained hashes, JUnit, inventory, package and executable evidence match. |
| T-11-07 — Published qualification and diagnostics disclosure | Medium | Mitigated | Public prose contains no raw save/snapshot content or user account paths. Durable route evidence contains metadata/digests only; generated payloads remain in private scratch. |
| T-11-SC — Dependency installation tampering | High | Mitigated | This work added no dependency or package-manager installation. The existing pinned public core and local toolchain remain the only inputs. |

## Security boundary

ASVS Level 1 is used only as a control taxonomy; this is not ASVS certification.
The SDK links a trusted core in-process. Read/write denial in the relocated
consumer is an operating-system test-path control, not a core sandbox or crash
containment boundary. No hosted, release, hardware, sibling-repository, or
other-platform operation was performed.

The security conclusion applies only to the selected generated DMG MBC1 route
on Darwin/arm64 and the evidence in the qualification record. It does not imply
Playstead adoption, portability, crash containment, or release readiness.
