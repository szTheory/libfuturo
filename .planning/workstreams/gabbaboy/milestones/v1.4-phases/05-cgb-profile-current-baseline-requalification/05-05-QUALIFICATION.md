---
phase: "05"
plan: "05"
status: passed
source_commit: "d6ce4dd0bbcedb070d23ee5bc863483b70e60ac9"
source_worktree_fingerprint: "sha256:71796c58ab76ed082b8118a2acc19d14950ed7ce2c3b615cb7ac13b4625f28a7"
preflight_invocation_count: 1
preflight_status: passed
preflight_exit_status: 0
preflight_gate_evidence: "gabbaboy_installed_mbc5_preflight: tests=media,save-restart checkout=denied build=denied result=pass"
canonical_invocation_count: 1
canonical_status: passed
canonical_started_at: "2026-11-15T15:32:30Z"
canonical_exit_status: 0
canonical_completed_at: "2026-11-15T15:38:44Z"
canonical_duration_seconds: 374
canonical_required_results: "80/80 passed"
canonical_ctest_results: "67/67 passed"
canonical_report_audit: complete
source_route_report_status: passed
required_results_status: present
ctest_output_status: present
canonical_source_report_path: "build/check/source-route.report"
canonical_source_report_sha256: "1310261f44e976aab01b830b64f38fccf457d21e49e7dd1a736672cda6228237"
canonical_installed_report_path: "build/check/relocation-reports/libfuturo-gabbaboy-relocate.seAk9dOo/installed-route.report"
canonical_installed_report_sha256: "0d21804d0182ce883c839c82f4d7d6aebf77458c1d728fd50ec161285eeab18a"
canonical_installed_report_identity: "sha256:0d21804d0182ce883c839c82f4d7d6aebf77458c1d728fd50ec161285eeab18a"
canonical_installed_report_status: passed
canonical_required_results_sha256: "7d92b921486ff8cd95ea0e5df1c1ab728ba6f9d3e2bad1c5c0fcf721e5a9bc0a"
canonical_log_path: "/private/tmp/libfuturo-gabbaboy-05-05-canonical-20261115T153230Z.log"
canonical_log_sha256: "19b2c3d7e0d2120eefd16562fcc8ee8b29edb7c02046e0f370d1c9a5c5c687e5"
---

# Phase 05 Plan 05 Qualification

This is the separate D-09 repair qualification. Plans 05-03 and 05-04 remain
historical failures; their records are not modified here.

## Source identity before qualification

| Field | Value |
|---|---|
| LibFuturo HEAD before preflight | `d6ce4dd0bbcedb070d23ee5bc863483b70e60ac9` |
| Scoped source worktree fingerprint | `sha256:71796c58ab76ed082b8118a2acc19d14950ed7ce2c3b615cb7ac13b4625f28a7` |
| Fingerprint method | `scripts/source-worktree-fingerprint.sh` over CMake, `cmake/`, `src/`, `include/`, `scripts/`, and `tests/` inputs |
| Host | macOS 26.6.2, Darwin/arm64 |

The report delimiter fix and its static producer assertion passed the cheap
checks before native qualification. No checkout or build permissions were
changed.

## MBC5 isolation preflight

Command: `bash tests/installed-consumer/relocate-gabbaboy.sh --preflight-mbc5 build/check`

preflight_invocation_count=1
preflight_status=passed
preflight_marker_written_at=2026-11-15T15:30:41Z
preflight_completed_at=2026-11-15T15:31:14Z
preflight_duration_seconds=8.401
preflight_exit_status=0
preflight_command_path=host-permitted
preflight_gate_evidence=gabbaboy_installed_mbc5_preflight: tests=media,save-restart checkout=denied build=denied result=pass
preflight_retained_relocation_report=none

The tool returned the command's stdout/stderr as one combined output stream;
it did not expose the streams separately. No retained report was found under
`build/check/relocation-reports` for this preflight.

Captured output:

```text
[  5%] Built target gabbaboy_core
[  5%] Built target nesturbator_cpu
[  8%] Built target muhtari_cartdb
[ 38%] Built target muhtari_objs
[ 38%] Built target muhtari_cpu
[ 79%] Built target nesturbator
[ 82%] Built target muhtari
[ 94%] Built target libfuturo
[100%] Built target gabbaboy_source_consumer
gabbaboy_installed_mbc5_preflight: tests=media,save-restart checkout=denied build=denied result=pass
```

The host-permitted command exited 0 and emitted the exact D-09 gate marker.
The relocated child sandbox launched, and reads from the checkout and build
paths were denied.

## Canonical source and installed qualification

Command: `./scripts/check.sh` (the one D-09 canonical invocation)

canonical_invocation_count=1
canonical_status=passed
canonical_started_at=2026-11-15T15:32:30Z
canonical_completed_at=2026-11-15T15:38:44Z
canonical_duration_seconds=374
canonical_exit_status=0
canonical_ctest_results=67/67 passed
canonical_required_results=80/80 passed
canonical_report_audit=complete
source_route_report_status=passed
required_results_status=present
ctest_output_status=present
canonical_installed_report_path=build/check/relocation-reports/libfuturo-gabbaboy-relocate.seAk9dOo/installed-route.report
canonical_installed_report_status=passed
canonical_log_path=/private/tmp/libfuturo-gabbaboy-05-05-canonical-20261115T153230Z.log
canonical_command_path=host-permitted

The host-permitted invocation exited zero. The 67 CTests completed in 217.46
seconds; the entire canonical command, including build, relocation, and
required-result validation, completed in 374 seconds. The log captures a single
combined stdout/stderr stream because the tool did not expose the streams
separately. Its SHA-256 and the generated source report, installed report, and
required-results table hashes are recorded in the frontmatter.

The source and installed route reports both have `route_status=passed`, the
same LibFuturo commit and worktree fingerprint, GabbaBoy v0.3.0 revision
`a3f3390451f9a893aa47475f15a722ada86daaa6`, and build ID
`sha256:fb0eff3c7f0963eb56daddacc79e20801f63f31acf6a94113089ae2d3dbf44a7`.
Both reports contain the separate `target=Darwin/arm64` field. The installed
report records checkout/build availability as unavailable under the relocated
consumer. It passed all 19 installed tests, including the CGB session,
refusal, and boundary cases.

Required result rows `consumer|source_gabbaboy_dmg` and
`consumer|installed_gabbaboy_dmg` both passed. The source route passed all
three CGB tests and the installed route passed its three corresponding CGB
tests. Existing DMG MBC1/MBC5, default-off, and other configured compatibility
regressions remained in the same canonical route; the validator reported all
80 required rows passing. No row was skipped or unsupported in the required
set. No retry was made.

The exact `source-route.report`, installed route report, `required-results.tsv`,
verification identity, and captured command log remain at the paths recorded
above. Plan 05-03 and Plan 05-04 records remain unchanged historical failures;
this Plan 05-05 result is a distinct passing attempt.

