# Phase 14 Final Battery Fresh-Process Evidence

## Final canonical run

The final contract and traceability changes were committed before running the unchanged canonical gate:

```sh
node $HOME/.codex/gsd-core/bin/gsd-tools.cjs run-with-timeout 600 -- bash -c './scripts/check.sh'
```

**Exit:** 0. The canonical run passed all 40 CTests and all 51 required-result validations. Both required battery A/B consumer rows passed independently: the source public consumer and the relocated installed public consumer. `installed_macos_host` also passed. No required row was skipped, disabled, or unsupported.

The focused contract command `cmake -P cmake/CheckContract.cmake` passed after the final wording update. The final post-wave canonical rerun also passed after the summary and tracking commits: configure took 1 second, required build 4 seconds, CTest 168 seconds, and all relocation stages 33 seconds (the battery fresh-process relocation took 21 seconds). The script does not emit a single aggregate wall-time value.

## Identity and scope

The final source commit is `cad84efdea82969dc2da580832ab6acad8486be4`. The run record reports a dirty worktree and tracked-source fingerprint `sha256:e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` (the empty tracked-diff fingerprint); pre-existing untracked workspace artifacts were left untouched. The runtime target was local Darwin/macOS 26.6.2 arm64, Apple clang 21, CMake 4.4.3, CTest 4.4.3, SDK 26.5.

The battery qualification is limited to Nesturbator v0.1.12 at source revision `2338608ab184f040620a30d17756f5e06a42d4e3`, build ID `nesturbator-2338608ab184f040620a30d17756f5e06a42d4e3`, API 1, behavior 9, native state format 3, profile `nesturbator-ntsc-v1`, configuration `nesturbator-default`, options `nesturbator-options-none-v1`, and generated MMC1 fixture `generated-battery-mmc1-v1` (40,976 bytes, SHA-256 `2282919ee95a168d9f37e972bce7858758eccc724bb3e40279b01735244673a9`). The source and installed routes use distinct LibFuturo build identities and distinct consumer artifacts.

| Route | LibFuturo build ID | LibFuturo archive SHA-256 | Nesturbator archive SHA-256 | Consumer executable SHA-256 |
|---|---|---|---|---|
| Source build | `sha256:b836055e25803e1a3df0bb15d833d1ecc1698ee553e039a23cae9773eec31c32` | `sha256:8e7774e6d8db80c3bc43c1c26c74190016199ad1103f1598bb3b0fb5ed83a244` | `sha256:b330eac00657f7a09b0d1c9505baf048e1df3b54c4fc641f8065ef41af1c4cc6` | `sha256:7776f8b5499c5eaacddc64ac3388809d0261ef2816fcda3faf2d1e4ba419f64a` |
| Relocated installed package | `sha256:2d83e31a173c3c39e7b7357309f26cb7fc79ae217ec8ff580c3427758838af66` | `sha256:4fdff2bd648fc0710d09ba7d469fa7c66caeda8890a03ec8e483df2749d5e098` | `sha256:71d255eed2342d7f7c97f2cdb2916640bffb2a6d762c0f5ee65819448cd8de86` | `sha256:1bcafba4a510740e210eb034348284bfb2545c218d76071c3c31698bdc972194` |

The source report recorded Process A and B exit 0, a 13,496-byte checkpoint with digest `sha256:4d8c6149cc2c821ae658f4ed3f72fd667df11c60a0655cb8242817e194996e93`, and refusal-baseline generation 47 local to B. The installed report recorded A and B exit 0, a 13,496-byte checkpoint with digest `sha256:fbf3814cf415c2836430ce6df5209e5ecf247d77058e804406b1518435d9c7b2`, and refusal-baseline generation 45 local to its B. Both reports record R3 imported before positive work, S2 restoring R2, preserved R3/acknowledgment through restore and pre-rename failure, exact R2 readback before acknowledgment, and the subsequent literal replay returning guest media to R3. Their runtime identities bind the envelope, native format, core/API/behavior and content fields.

## Report references and digests

All paths below are relative to the checkout. Reports contain identities and test observations; raw checkpoint, save, and ROM bytes were not added to tracked files.

| Artifact | SHA-256 |
|---|---|
| `build/check/verification-identity.txt` | `28286bb45461d05f1f2e1987bf07569f5557ea4995f54871871353c0c0bb6cd0` |
| `build/check/required-results.tsv` | `0e79e1f90a2cc7cd5bac2c44f0d3c55dbe5d07fdb125cf016e74c560bb1915ba` |
| `build/check/ctest-results.junit.xml` | `d4180d4a040ee2cf3883ad2cf7f8ff47fefeff9907d794f029fe4d441decb016` |
| `build/check/ctest-inventory.json` | `8db232b21878b456385a3f4bad888f1a0cff95cbdd3a049071d662d3187a3388` |
| `build/check/ctest-process-facts.txt` | `f9a13186e7acbcb5ff66776c821ed8bb2c70c1e460c9719e006e1c3d17e46113` |
| `build/check/ctest-output.log` | `c3baa822000de36c042a2df912532deb3d4e0c357b949918bc93e2fdd9037c04` |
| `build/check/fresh-process-source-report.txt` | `59ee43c8e54e350b2f9b02941c381bf2090483882b986eed63198ad50ec01934` |
| `build/check/battery-fresh-process-source-report.txt` | `7d56dade50a57e5fa31a1125814430b8cccc273098d970de9b54bbbce0f7e6c2` |
| `build/check/relocation-reports/relocate-libfuturo-relocate.0nruNu.txt` | `0a2d6c82c1e04b82810b0e47a7cc11419e75bee0e34be6656b2cf08ddc4c72b1` |
| `build/check/relocation-reports/relocate-libfuturo-relocate.K2r26r.txt` | `ae33e4b043705e3a67b14c1834b3b42909a271e95706a211bde8cd4ba5064161` |
| `build/check/relocation-reports/relocate-libfuturo-relocate.Ocmj7R.txt` | `0f082c679326db68c87a2f740e0dbaf881e350e85795cd4d12c3f2fc27ac889c` |
| `build/check/relocation-reports/relocate-libfuturo-relocate.hjgGSk.txt` | `26d4512e317b836da66a14ae1b8c62556ce4096d1167bc7ddbef18c860364515` |
| `build/check/battery-fresh-process-relocation-consumer.log` | `753f6a8446097090cd728668332f0aee37f984d1ae086c885cd0b46529c09a21` |

The canonical identity record binds run `libfuturo-relocate.0nruNu`; the installed battery report has its own relocation identity `libfuturo-relocate.Ocmj7R`. Its required-result inventory marks both `source_battery_fresh_process_snapshot` and `installed_consumer_battery_fresh_process_snapshot` passed with complete reports and artifact identities. The CTest JUnit and log mark all 40 registered tests passed, including `contract_traceability`, `nesturbator_battery_fresh_process_snapshot`, and `required_result_controls`.

## Limits and environment

This is orderly-close and process-exit evidence on the local macOS arm64 host for the exact source and relocated installed consumers above. It does not qualify abrupt exit, crash, power loss, `fsync`, uncertain post-rename recovery, another build/core/profile/layout/target/architecture, a stable ABI or snapshot format, physical hardware, or a browser runtime. The trusted in-process core and unkeyed integrity digests are not a sandbox or authentication mechanism. No public release, hardware run, CI change, or separate v1.3 gameplay gate was performed.

A restricted-shell canonical attempt in the preceding plan hit macOS AVFAudio component initialization; the unchanged canonical gate passed through the host escalation path in this plan, including `installed_macos_host`. No check was weakened or skipped. No maintainer UAT is required for this plan.
