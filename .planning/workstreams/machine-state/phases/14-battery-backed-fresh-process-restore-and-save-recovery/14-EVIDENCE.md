# Phase 14 Final Battery Fresh-Process Evidence

## Final canonical run

The final contract and traceability changes and the post-review repeated-refusal fix were committed before running the unchanged canonical gate:

```sh
node $HOME/.codex/gsd-core/bin/gsd-tools.cjs run-with-timeout 600 -- bash -c './scripts/check.sh'
```

**Exit:** 0. The final canonical run passed all 40 CTests and all 51 required-result validations. Both required battery A/B consumer rows passed independently: the source public consumer and the relocated installed public consumer. `installed_macos_host` also passed. No required row was skipped, disabled, or unsupported. The focused source battery CTest passed (1/1, 1.08 seconds), and a standalone relocated installed battery route passed after the fix; the final canonical run followed both focused checks, leaving its report paths and hashes current on disk.

The contract traceability CTest passed in the canonical run. The final canonical CTest suite took 168.60 seconds; the script does not emit a single aggregate wall-time value.

## Identity and scope

The final canonical run was bound to source commit `454dc20ce7934ea095efb7863d2f33113d181eca`, which includes the tested source fix from `e4b9b0e6bad6b28ddfbe1b182890ae7c1ed3ed1e` plus the phase evidence and review records. The run record reports a dirty worktree and tracked-source fingerprint `sha256:e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` (the empty tracked-diff fingerprint); pre-existing untracked workspace artifacts were left untouched. The runtime target was local Darwin/macOS 26.6.2 arm64, Apple clang 21, CMake 4.4.3, CTest 4.4.3, SDK 26.5.

The battery qualification is limited to Nesturbator v0.1.12 at source revision `2338608ab184f040620a30d17756f5e06a42d4e3`, build ID `nesturbator-2338608ab184f040620a30d17756f5e06a42d4e3`, API 1, behavior 9, native state format 3, profile `nesturbator-ntsc-v1`, configuration `nesturbator-default`, options `nesturbator-options-none-v1`, and generated MMC1 fixture `generated-battery-mmc1-v1` (40,976 bytes, SHA-256 `2282919ee95a168d9f37e972bce7858758eccc724bb3e40279b01735244673a9`). The source and installed routes use distinct LibFuturo build identities and distinct consumer artifacts.

| Route | LibFuturo build ID | LibFuturo archive SHA-256 | Nesturbator archive SHA-256 | Consumer executable SHA-256 |
|---|---|---|---|---|
| Source build | `sha256:6b95d2220972671944101b34c6eefd4f602549b91fe9a85b6eb05217b9b2cc67` | `sha256:01066e7c6ad27ebd1e629a59d32c6ff9444a72055e0353fbf5bc8e7bccef660a` | `sha256:b330eac00657f7a09b0d1c9505baf048e1df3b54c4fc641f8065ef41af1c4cc6` | `sha256:1cb74098ef0a2d5e84969ea31fc17f0865dfb9b6f172d2ffbfeb415fad798280` |
| Relocated installed package | `sha256:d5784eab9b43b7297b396e19480a5babb651b1d37a692fec42aa9aaf15aa28a9` | `sha256:cdc2bb2ca6cf4eef572dd6fc40c83ea975d88a061cab6dd1da4aa003e03f2414` | `sha256:5a1ff9a8f40e4deecd6ec51a01a46ce2d40eb4b96cc7a96e9da4292d4189c2c7` | `sha256:2ed1e482b596ae3bb57106ec75ae386ad8070ef531684a9160d4732aafdfce5c` |

The source report recorded Process A and B exit 0, a 13,496-byte checkpoint with digest `sha256:66309529ba9822cb7c6af23ea0783a8ae815e68e6b6e9ef45a255acf5e8ca242`, and refusal-baseline generation 45 local to B. The installed report recorded A and B exit 0, a 13,496-byte checkpoint with digest `sha256:397b25cf5377ec1644383cbac50f8a952a72ce78ad9e5a60aeca809cdcbf9b36`, and refusal-baseline generation 45 local to its B. Both reports record R3 imported before positive work, S2 restoring R2, preserved R3/acknowledgment through restore and pre-rename failure, exact R2 readback before acknowledgment, and the subsequent literal replay returning guest media to R3. Their runtime identities bind the envelope, native format, core/API/behavior and content fields. Each repeated invalid-restore row now follows an immediate complete preservation-vector check.

## Report references and digests

All paths below are relative to the checkout. Reports contain identities and test observations; raw checkpoint, save, and ROM bytes were not added to tracked files.

| Artifact | SHA-256 |
|---|---|
| `build/check/verification-identity.txt` | `99baa9e8fb9b55c931785aea4ddee683dc327d7d1efbc61f704f6fe46cf7a466` |
| `build/check/required-results.tsv` | `33c7dc77d9ea42beb7563902979e497441be82c5a942bb7f0aa3def9a2a804b2` |
| `build/check/ctest-results.junit.xml` | `faebff58e54a6db3ae3b9174736cff9aaa0b65d5b20776d8ccd9d8fb48f3002b` |
| `build/check/ctest-inventory.json` | `b9c355bbff3e0de226a1d228be3474fbe51b77818d7c683113718341db603069` |
| `build/check/ctest-process-facts.txt` | `779c7f51267f5ef572d9d998c57d084b92b6f2ceed2ce18fc943d4e62da1d011` |
| `build/check/ctest-output.log` | `ad1d4c36cf2831a05b026e4ecdbfaf4c2484bd69e08467174b78b7a38041d9fd` |
| `build/check/fresh-process-source-report.txt` | `48e49fae7e2d70cdce1b97f40dc63e629026b5e7367158a744e4ac2bb45ffead` |
| `build/check/battery-fresh-process-source-report.txt` | `3538cbf09165d09e571bfbd44f724552f26545f9abc2d05c78633ed5976502d0` |
| `build/check/relocation-reports/relocate-libfuturo-relocate.5PMvKn.txt` | `02a2e0b3427716f9da4f4fbd645e0a94893612243367b71555256180536faa53` |
| `build/check/relocation-reports/relocate-libfuturo-relocate.Ez9Nbg.txt` | `8ddc66c35f90ee5c562b06081b9b5172aaed1ee4d2699941863c3f7ebe86b5f0` |
| `build/check/relocation-reports/relocate-libfuturo-relocate.tcZJSc.txt` | `244c728afa7ed89435b154ad7c82bc473af7f664dbb3a96318814dd1a708c6d1` |
| `build/check/relocation-reports/relocate-libfuturo-relocate.zFjDtH.txt` | `5bdea3c4dc31c7664a23fc091bd9b2c92923d7a4a3b7d5c53698984603658f1a` |
| `build/check/battery-fresh-process-relocation-consumer.log` | `da8ee095f5574bd112f6fe971395e1d221fcf9db95d657e061e36648c74997f1` |

The canonical identity record binds run `libfuturo-relocate.5PMvKn`; the installed battery report has its own relocation identity `libfuturo-relocate.tcZJSc`. The identity manifest and required-results inventory agree on the source report hash and installed report hash. Both `source_battery_fresh_process_snapshot` and `installed_consumer_battery_fresh_process_snapshot` passed with complete reports and artifact identities. The CTest JUnit and log mark all 40 registered tests passed, including `contract_traceability`, `nesturbator_battery_fresh_process_snapshot`, and `required_result_controls`.

## Limits and environment

This is orderly-close and process-exit evidence on the local macOS arm64 host for the exact source and relocated installed consumers above. It does not qualify abrupt exit, crash, power loss, `fsync`, uncertain post-rename recovery, another build/core/profile/layout/target/architecture, a stable ABI or snapshot format, physical hardware, or a browser runtime. The trusted in-process core and unkeyed integrity digests are not a sandbox or authentication mechanism. No public release, hardware run, CI change, or separate v1.3 gameplay gate was performed.

A restricted-shell canonical attempt in the preceding plan hit macOS AVFAudio component initialization; the unchanged canonical gate passed through the host escalation path in this plan, including `installed_macos_host`. No check was weakened or skipped. No maintainer UAT is required for this plan.
