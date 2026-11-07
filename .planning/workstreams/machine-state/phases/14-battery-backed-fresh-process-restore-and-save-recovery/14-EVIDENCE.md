# Phase 14 Final Battery Fresh-Process Evidence

## Final canonical run

The final contract and traceability changes and the post-review repeated-refusal fix were committed before running the unchanged canonical gate:

```sh
node $HOME/.codex/gsd-core/bin/gsd-tools.cjs run-with-timeout 600 -- bash -c './scripts/check.sh'
```

**Exit:** 0. The canonical run passed all 40 CTests and all 51 required-result validations. Both required battery A/B consumer rows passed independently: the source public consumer and the relocated installed public consumer. `installed_macos_host` also passed. No required row was skipped, disabled, or unsupported. After the canonical run, the focused source battery CTest passed (1/1, 1.08 seconds) and a standalone relocated installed battery route passed; both used this same committed source identity.

The contract traceability CTest passed in the canonical run. The canonical CTest suite took 177.56 seconds; the script does not emit a single aggregate wall-time value.

## Identity and scope

The final source commit is `e4b9b0e6bad6b28ddfbe1b182890ae7c1ed3ed1e`. The run record reports a dirty worktree and tracked-source fingerprint `sha256:e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` (the empty tracked-diff fingerprint); pre-existing untracked workspace artifacts were left untouched. The runtime target was local Darwin/macOS 26.6.2 arm64, Apple clang 21, CMake 4.4.3, CTest 4.4.3, SDK 26.5.

The battery qualification is limited to Nesturbator v0.1.12 at source revision `2338608ab184f040620a30d17756f5e06a42d4e3`, build ID `nesturbator-2338608ab184f040620a30d17756f5e06a42d4e3`, API 1, behavior 9, native state format 3, profile `nesturbator-ntsc-v1`, configuration `nesturbator-default`, options `nesturbator-options-none-v1`, and generated MMC1 fixture `generated-battery-mmc1-v1` (40,976 bytes, SHA-256 `2282919ee95a168d9f37e972bce7858758eccc724bb3e40279b01735244673a9`). The source and installed routes use distinct LibFuturo build identities and distinct consumer artifacts.

| Route | LibFuturo build ID | LibFuturo archive SHA-256 | Nesturbator archive SHA-256 | Consumer executable SHA-256 |
|---|---|---|---|---|
| Source build | `sha256:b686db12215436a3b47ccb020bfd90d51908bf9c3b89f16f670c6e5ced148778` | `sha256:658a92e9d6e4e4feae492ae07e1c07000fd09e0568ada11699df25690c559c39` | `sha256:b330eac00657f7a09b0d1c9505baf048e1df3b54c4fc641f8065ef41af1c4cc6` | `sha256:6219536b2c3aab41bbf97e5a4f2ee9e9fa6cb19f0737535c78f5fb1ac93cda4b` |
| Relocated installed package | `sha256:d16f5b5aaade14dadae84adb55c734f370c658a8302f5853b90519305968b268` | `sha256:c951ae0a5dd0513b7f31f28f9e51e474ccd5f144ea920527c6e62a12be5ab2af` | `sha256:a5dff04cec2839d129501964000eb7646db0626bb739885b04f855620210e646` | `sha256:000bf9a413a0e24378f1ff0d3f7d408118cdb5873d35248ec281f975a66683f9` |

The source report recorded Process A and B exit 0, a 13,496-byte checkpoint with digest `sha256:1240ef546d3c5a3f45ca1e6eb72c6110c5b884d5769122a52c2f22acbb9958a5`, and refusal-baseline generation 45 local to B. The installed report recorded A and B exit 0, a 13,496-byte checkpoint with digest `sha256:ac28f42e386a10fe86c065fefcb0da97debde47bac06d18368a84a1365a9f981`, and refusal-baseline generation 45 local to its B. Both reports record R3 imported before positive work, S2 restoring R2, preserved R3/acknowledgment through restore and pre-rename failure, exact R2 readback before acknowledgment, and the subsequent literal replay returning guest media to R3. Their runtime identities bind the envelope, native format, core/API/behavior and content fields. Each repeated invalid-restore row now follows an immediate complete preservation-vector check.

## Report references and digests

All paths below are relative to the checkout. Reports contain identities and test observations; raw checkpoint, save, and ROM bytes were not added to tracked files.

| Artifact | SHA-256 |
|---|---|
| `build/check/verification-identity.txt` | `5990a0934f71d2be39780631ad34b1ba900b4b7a8102e1a1ae9f442184866280` |
| `build/check/required-results.tsv` | `e95a6d6b33aed01051095536a7a8f3711ea00b0e0e02d72a899905642121a756` |
| `build/check/ctest-results.junit.xml` | `2b3cc2a33889508310b1416149618a8c154af5bdb553708eaeda2e76c963d6a0` |
| `build/check/ctest-inventory.json` | `ba052027ea8cc8a2819f98d5ae68d28eea8313d7c64a0830d27b5e61c419666f` |
| `build/check/ctest-process-facts.txt` | `1d51d70c2e12c87216ec22e214a9e053a141f56dd07e439a2a2fd2d3903af95e` |
| `build/check/ctest-output.log` | `ba020a98172793ad22343432f24506a5af6fcf28cceadfc46eebcb990a8ebe73` |
| `build/check/fresh-process-source-report.txt` | `ba8daec619227557d86e586e4c8cf53ba83d0a97a28988723f31690cc56f6cb2` |
| `build/check/battery-fresh-process-source-report.txt` | `74b61c50345c787e66d9c8ef8fbc65d013b470ac60806ff6cec0f62ae1657d1f` |
| `build/check/relocation-reports/relocate-libfuturo-relocate.OIGAy7.txt` | `0489a7c6b6591fbbd950482cfc34f641e21aa55f94a9c09307360c5535dedb1c` |
| `build/check/relocation-reports/relocate-libfuturo-relocate.unhjd7.txt` | `3bf8b029588c27f15672d196b2de0274f71202354258390b01b579cea671ffc5` |
| `build/check/relocation-reports/relocate-libfuturo-relocate.XMU6rO.txt` | `43a1dd8d8c8e8d29747dede1b00d95daa9d7305fa776c11a7e219ae8768f14ed` |
| `build/check/relocation-reports/relocate-libfuturo-relocate.HYw1gp.txt` | `07fbd619e43a4d6a7365e7ec985731936cdef16f1b93e4232e6d0d5e3b81acea` |
| `build/check/battery-fresh-process-relocation-consumer.log` | `362ca64cecfbea910f890dd03edcd66c9d41d5af0a0d216631e5fe91176b7a71` |

The canonical identity record binds run `libfuturo-relocate.OIGAy7`; the installed battery report has its own relocation identity `libfuturo-relocate.XMU6rO`. Its required-result inventory marks both `source_battery_fresh_process_snapshot` and `installed_consumer_battery_fresh_process_snapshot` passed with complete reports and artifact identities. The CTest JUnit and log mark all 40 registered tests passed, including `contract_traceability`, `nesturbator_battery_fresh_process_snapshot`, and `required_result_controls`. A separate post-canonical focused installed run is recorded as `build/check/relocation-reports/relocate-libfuturo-relocate.y1hHmq.txt` (SHA-256 `6e331fcf6ae8c91471f0b438b304622b75b050c0e1f77428ee54c8265970524a`).

## Limits and environment

This is orderly-close and process-exit evidence on the local macOS arm64 host for the exact source and relocated installed consumers above. It does not qualify abrupt exit, crash, power loss, `fsync`, uncertain post-rename recovery, another build/core/profile/layout/target/architecture, a stable ABI or snapshot format, physical hardware, or a browser runtime. The trusted in-process core and unkeyed integrity digests are not a sandbox or authentication mechanism. No public release, hardware run, CI change, or separate v1.3 gameplay gate was performed.

A restricted-shell canonical attempt in the preceding plan hit macOS AVFAudio component initialization; the unchanged canonical gate passed through the host escalation path in this plan, including `installed_macos_host`. No check was weakened or skipped. No maintainer UAT is required for this plan.
