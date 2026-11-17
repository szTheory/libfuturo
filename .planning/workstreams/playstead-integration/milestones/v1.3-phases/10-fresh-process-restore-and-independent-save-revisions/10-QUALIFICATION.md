---
phase: 10-fresh-process-restore-and-independent-save-revisions
status: qualified
qualification: local-source-consumer
source_commit: 1b897a85b9b31f51a3631fd914f1204c5dd7a324
source_worktree_fingerprint: sha256:447f3082cf39b9e88d4e469db7dd23c67f9032af652b8f2a86c7fb491df958f2
target: Darwin/arm64
compiler: Xcode-selected Clang
sdk: macOS SDK 26.5
core_revision: a3f3390451f9a893aa47475f15a722ada86daaa6
fixture_sha256: 6a390ee39a3a8d72d84d924241332e6308aebe32a3b34d489ec44e8ddeb85c1a
---

# Phase 10 local source-consumer qualification

Phase 10 qualifies the orderly fresh-process snapshot and save-revision journey
for the exact generated DMG MBC1 route on local macOS arm64. It does not qualify
an installed package, Playstead runtime integration, crash recovery, or other
targets.

## Qualified identity

| Item | Value |
|---|---|
| Source commit at gate start | 1b897a85b9b31f51a3631fd914f1204c5dd7a324 |
| Dirty-worktree source fingerprint | sha256:447f3082cf39b9e88d4e469db7dd23c67f9032af652b8f2a86c7fb491df958f2 |
| Target | macOS Darwin/arm64 |
| Compiler / SDK | Xcode-selected Clang / macOS SDK 26.5 |
| GabbaBoy | 0.3.0, source revision a3f3390451f9a893aa47475f15a722ada86daaa6 |
| Profile / configuration | gabbaboy-dmg-v1 / gabbaboy-dmg-default |
| Cartridge | Generated DMG MBC1 type $03, 32 KiB ROM, 8 KiB battery RAM, no RTC or rumble |
| Generated fixture | SHA-256 6a390ee39a3a8d72d84d924241332e6308aebe32a3b34d489ec44e8ddeb85c1a |
| Supplemental consumer build identity | SHA-256 a5141efd6cf2ad88ef6bc4d78eefc39b252c41120bbe893c7d81b98a65d729c5 |

The full gate recorded the same source fingerprint before the run, after
preflight, after source regressions, after default-off, after API 8 compilation
and regressions, and at completion.

## Canonical gate result

The command **bash scripts/check-gabbaboy-snapshot.sh --fresh-process** passed
with this required final marker:

    mode=fresh-process source-tests=50 default-off=pass api8-tests=9 focused-tests=10 fingerprint=447f3082cf39b9e88d4e469db7dd23c67f9032af652b8f2a86c7fb491df958f2 result=pass

All selected tests passed with zero skips:

| Route | Membership and result | Evidence |
|---|---|---|
| Main source and compatibility route | 50/50 tests; 9 target mappings. Includes Phase 9 snapshot tests, eight CGB MBC5 source tests, and Phase 10 journey/control tests. | build/gabbaboy-snapshot-phase9/phase10-source.expected-tests.txt, phase10-source.tests.txt, phase10-source.expected-targets.txt, phase10-source.targets.txt, phase10-source.inventory.json, phase9-source.xml |
| Default-off | 1/1 test; GabbaBoy and Muhtari remain disabled. | build/gabbaboy-snapshot-phase9-default/phase9-default.expected-tests.txt, phase9-default.inventory.json, phase9-default-off.xml |
| API 8 | 9/9: muhtari_api8_profile, muhtari_api8_pal_profile, muhtari_api8_fixture_boundary, muhtari_api8_fixture_oracle_controls, muhtari_api8_snapshot_contract, gabbaboy_source_snapshot_replay, gabbaboy_source_snapshot_capture, gabbaboy_source_snapshot_refusals, gabbaboy_source_snapshot_oracle_controls. | build/gabbaboy-snapshot-phase9-api8/phase9-api8.expected-tests.txt, phase9-api8.inventory.json, phase9-api8.xml |
| Focused fresh-process set | 10/10: gabbaboy_source_battery_media, gabbaboy_source_battery_refusals, gabbaboy_source_save_envelope_refusals, gabbaboy_source_save_restart, gabbaboy_source_snapshot_capture, gabbaboy_source_snapshot_oracle_controls, gabbaboy_source_snapshot_refusals, gabbaboy_source_snapshot_replay, gabbaboy_source_snapshot_save_oracle_controls, gabbaboy_source_snapshot_save_restart. | build/gabbaboy-snapshot-phase9/phase10-focused.expected-tests.txt, phase10-focused.inventory.json, phase10-focused.xml, phase10-focused.log |

The complete source-to-target map and JUnit membership are retained in those
files. The main inventory SHA-256 is
91e8270305b312d7f94770da632886e50850e0ad0cab9454aeea9cf69261c78e; the expected
main test list is e70dbd09bf2f17c42a12edb51f30514a1e430326821839e2033537dd8f017306;
the target map is 4249f1831827b1fdc931e7dc196d2dc162937035567140b0f23f3d99bd393970.
The source fingerprint ledger is
7ed12ecbde98ed83659b3c4a8c43eed6c5ea73fc2d31f3257e755400821b70a4, and the
canonical wrapper log is
ef47a849633d0a8ab555df14a2fcc9001a754c348a35fc4361db6bdf09498e96.

The main JUnit records canonical producer PID 78757 and restorer PID 78758 as
distinct processes with matching fixture identity. Its result row is in
build/gabbaboy-snapshot-phase9/phase10-focused.xml. The 50-test main JUnit is
build/gabbaboy-snapshot-phase9/phase9-source.xml (SHA-256
bbcad14ed1fec67562d4b9ea03d2beed3fa42457bb03bb24ef9e61fea95d3a31).

## R2/R3 digest capture

The canonical supervisor validates R2/R3 digests but discards successful child
stdout. A separate digest capture used the same built consumer identity,
generated fixture digest, source fingerprint, profile, and configuration. Its
producer and restorer PIDs are 82804 and 82805; these supplemental PIDs are not
the canonical gate PIDs.

| Value | SHA-256 or extent |
|---|---|
| R2 snapshot | 197,880 bytes; cc9f99dddb06c7865886a93dbbfc590fb980c053bd59c40253e04706d677327c |
| R2 full media payload | 373555c6a1f40b07b15b3724756f4a93dd914d5a76e53d28ecb2da984d65456c |
| R3 full media payload | b66fc89de21de5db600774161b55429f03b4cbb58777b85a0612960820518d32 |
| Selected R3 envelope | 560afe9a482a83adad6f818f13ef28ca0708ab4e005adc4c6aa6e05b4903d812 |
| Explicit R2 replacement envelope | 5dcf17d0fec0363c7e785f85e108a445603732622f43a6a811af2faf18ec9805 |

Producer and restorer records are retained in
build/gabbaboy-snapshot-phase9/phase10-role-evidence.tYnchJ/producer.log and
restorer.log; fixture.log records the generated 32 KiB fixture digest. The
snapshot in that scratch directory hashes to the R2 snapshot digest above. The
generated ROM, snapshot, and save are untracked build artifacts.

The supplemental snapshot records adapter behavior revision 5 at header offset
252. Its signed native-clock delta at offset 444 is 0. The field is
native_clock minus cumulative_frames times 140448 plus instruction_debt,
encoded as a little-endian signed 64-bit integer. Zero is the observed value
for this supplemental R2 snapshot, not a general timing guarantee.

## Behavior and limits

The producer captured machine state at R2, then durably selected R3 and exited.
A distinct normal-exit process validated/imported R3 and restored R2 before any
positive advancement. Full R2 media, the selected R3 envelope, and the
reconstructed restorer-local acknowledgment remained exact. An injected
pre-rename R2 replacement failed without changing R3 or the restored guest. A
fresh explicit R2 replacement was reopened and verified before acknowledgment;
the independent literal frame-3 continuation then passed.

The host revision acknowledgment is process-local and reconstructed from the
validated selected R3 record; no persisted monotonic host revision counter is
claimed. The SHA-256 checksum detects corruption but does not authenticate
provenance. The selected native core remains trusted in-process code, so a
core failure can affect its host.

Qualification is limited to generated DMG MBC1 type $03 content, this pinned
core/build/profile/configuration, and the local macOS arm64 source consumer.
Installed relocation, Playstead runtime integration, crash or power-loss
durability, cross-process locking, other cartridge layouts, other platforms,
hosted CI, hardware, release, and publication are not qualified by Phase 10.
