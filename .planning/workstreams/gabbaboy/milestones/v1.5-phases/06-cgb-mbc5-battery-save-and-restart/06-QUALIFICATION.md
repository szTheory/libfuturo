---
phase: 06-cgb-mbc5-battery-save-and-restart
plan: "04"
status: qualified
qualification: qualified
canonical_source_commit: 74afa7daa9b46fd1b8b9729b0925c0e1f30f00e5
canonical_source_fingerprint: sha256:885882db8abad9a8af0deaff50cd29e7217a3a7351b180572b5d8fcd30059932
target: Darwin/arm64
core_revision: a3f3390451f9a893aa47475f15a722ada86daaa6
fixture_sha256: 0ae72990f785d63a4f7723edcf6c7c3833c7ffb2c4d1cf72a60c75a393537808
---

# Phase 6 CGB MBC5 battery qualification

## Outcome

Phase 6 qualifies the selected native CGB MBC5 battery-save behavior for the
local macOS arm64 source and relocated-installed consumer routes. The final
source and installed reports bind to commit
74afa7daa9b46fd1b8b9729b0925c0e1f30f00e5 and worktree fingerprint
sha256:885882db8abad9a8af0deaff50cd29e7217a3a7351b180572b5d8fcd30059932.

The support boundary is one native CGB cartridge with $143=$80, $147=$1B,
$148=$00, and $149=$02: a 32 KiB ROM and 8 KiB battery-backed RAM. The
generated fixture digest is
sha256:0ae72990f785d63a4f7723edcf6c7c3833c7ffb2c4d1cf72a60c75a393537808.
The tested core is pinned GabbaBoy 0.3.0 at
a3f3390451f9a893aa47475f15a722ada86daaa6.

## Final evidence

| Gate | Result and evidence |
|---|---|
| Source route | Passed 28 source CTests. All eight CGB MBC5 source cases passed. build/check/source-route.report, SHA-256 8878c619a659cc7d1ef343bc004f6d04953b86f161789616a0bf4a061e6e6ba5; matching source fingerprint. |
| Relocated installed route | Passed 27 installed CTests. All eight CGB MBC5 installed cases passed with the required checkout/build denial. build/check/relocation-reports/libfuturo-gabbaboy-relocate.BafUKIPD/installed-route.report, SHA-256 a22f65adcacf21a12fe717d644a9a583ec0be0be4fc3c5cc4d4ebae63508bc3f; matching source fingerprint and installed package identity. |
| Canonical suite | bash scripts/check.sh completed with CTest 75/75 and required-results validation required=88 passed=88. The hosted-current-profile row remains explicitly unsupported for this local target. build/check/ctest-output.log SHA-256 0ea3394e396c57ea3e14e4930117036d4027f1644a459822b79668151c3e12f5; JUnit 9905f86cfe6cf36c2cb12283bfeffcf09df7e64a8dbb0dedcf4c3a5221688f20; inventory 8ee28f363e8f50ce8a393d2236f3082f354516d3406275fc76d8861427642a5c; process facts 68242e9d330d81c2fc163d493526c6e907cfa2748d74be66229df8b206769a65; required-results 30edc89a6c490348b94f06affcd2bf814151577900ee6643345189823b4ad65e. |
| Isolation controls | build/check/verification-identity.txt records macos-per-process-read-write-deny, the child denial control, preserved host access, and passing configure/build/run stages. SHA-256 a04e55cefb4f13c0a55a46d1cc94a6b718f269915afe88106d70b0cb08cf2064. |
| API 8 compatibility | Sequential bash scripts/check-muhtari-api8.sh passed 17/17 on the same fingerprint; source and installed result reports were independently verified. Run api8-20261116T005540Z-6713: source report SHA-256 01df4616734a388c700c35eb88380dc03c4b663f5d528c991e5dcb88a6140fa7; installed report fda13730aa9e9e6c18fda761af2a241e934c79d07a37407876cf0c6216717cee; required-results 370463aac8c640e03505f25f1daebebde0b0a05378c26fdf0ab0b493bb2874f3; source process facts 81ca8d30f73773c91a85b3f17c87531577fc8d6d7943e5becbb1b6266a553139; installed process facts a58908249b0a271b3c1638385262f4689f7809f59bceaf13440b12781e15c1fa. |
| Cheap final gates | The fixture/header and source consumer preflight passed; the focused source CGB MBC5 suite passed 8/8; support contract, evidence mutation controls, and shell syntax checks passed at the final fingerprint. |

The final host-shell route ran outside the restricted Codex process context. A
disposable scratch control showed the per-process deny profile could block child
access while preserving parent access. The final installed consumer and canonical
suite then passed those same controls. This establishes the working route; it
does not establish the precise operating-system cause of the earlier EPERM.

Docker Desktop was not used: its macOS containers run in a Linux VM and cannot
provide this Darwin/AppKit or macOS per-process isolation evidence. Its daemon
already had 25 unrelated running containers. No VM was installed or provisioned;
a VM was unnecessary after the native host route passed. The environment
comparison, tradeoffs, footguns, and future container guidance are in
[Phase 6 environment research](../../research/phase6-test-environment-options.md).

## Superseded attempts

Earlier evidence remains historical and does not replace the final fingerprint:

- At fingerprint 80e2df7e, source cases passed but the canonical suite stopped at
  70/75 after sandbox denial and incomplete staged CGB headers; API 8 stopped at
  16/17 on the same sandbox denial. The original logs remain in
  build/gabbaboy/phase06-04-final-route/check-resume.log and
  build/gabbaboy/phase06-04-final-route/api8.log.
- At fingerprint fa9adf58, the two package-mode checks passed after adding the
  fixture and oracle headers. The first native-host canonical attempt then found
  those headers were still missing from the staged macOS host consumer. The
  staging list and its contract assertion were corrected.
- At fingerprint 0cb8d827, the corrected route passed. Updating the support
  contract from pending to the now-qualified local scope changed the source
  fingerprint once more, so the final canonical and API 8 routes above were run
  again at 885882db.

There are no current failed or missing required checks. Unsupported or
unqualified scope remains separate from passing evidence.

## Limits

This qualifies only generated software fixtures through public source and
relocated-installed consumers on local macOS arm64 with the pinned core. It does
not qualify other CGB topologies, compatibility-mode battery, RTC, rumble,
snapshots, cross-process locking, power-loss or crash durability, hardware,
browser or other platforms, hosted CI, game-level compatibility, or release
publication.
