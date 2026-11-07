# Phase 14 Final Battery Fresh-Process Evidence

## Final canonical run

The final contract and traceability changes were committed before running the unchanged canonical gate:

```sh
node $HOME/.codex/gsd-core/bin/gsd-tools.cjs run-with-timeout 600 -- bash -c './scripts/check.sh'
```

**Exit:** 0. The canonical run passed all 40 CTests and all 51 required-result validations. Both required battery A/B consumer rows passed independently: the source public consumer and the relocated installed public consumer. `installed_macos_host` also passed. No required row was skipped, disabled, or unsupported.

The focused contract command `cmake -P cmake/CheckContract.cmake` passed after the final wording update. The combined `git diff --check` plus focused contract invocation completed in 0.1 seconds. The final canonical run recorded configure at 1 second, required build at 5 seconds, CTest at 168.65 seconds (168 seconds in the identity record), and battery relocation at 21 seconds. The script does not emit a single aggregate wall-time value.

## Identity and scope

The final source commit is `30762198fc9112f17d8045c3b6bc28dc354e10fc`. The run record reports a dirty worktree and tracked-source fingerprint `sha256:e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` (the empty tracked-diff fingerprint); pre-existing untracked workspace artifacts were left untouched. The runtime target was local Darwin/macOS 26.6.2 arm64, Apple clang 21, CMake 4.4.3, CTest 4.4.3, SDK 26.5.

The battery qualification is limited to Nesturbator v0.1.12 at source revision `2338608ab184f040620a30d17756f5e06a42d4e3`, build ID `nesturbator-2338608ab184f040620a30d17756f5e06a42d4e3`, API 1, behavior 9, native state format 3, profile `nesturbator-ntsc-v1`, configuration `nesturbator-default`, options `nesturbator-options-none-v1`, and generated MMC1 fixture `generated-battery-mmc1-v1` (40,976 bytes, SHA-256 `2282919ee95a168d9f37e972bce7858758eccc724bb3e40279b01735244673a9`). The source and installed routes use distinct LibFuturo build identities and distinct consumer artifacts.

| Route | LibFuturo build ID | LibFuturo archive SHA-256 | Nesturbator archive SHA-256 | Consumer executable SHA-256 |
|---|---|---|---|---|
| Source build | `sha256:4b3529bd7132ae42cc171dedf499d90fdf4a0bb7f6433ac62a4d052c19612e3b` | `sha256:6430341f346c653216428b174a125843fcf02cb95c71c5e36305e6e6f1bdbfa2` | `sha256:b330eac00657f7a09b0d1c9505baf048e1df3b54c4fc641f8065ef41af1c4cc6` | `sha256:dfef0d2e480005ec73ee23f66b7b9e8f118547257bbefc67e20caadd4f748752` |
| Relocated installed package | `sha256:e81c55fd9b800273c261ffd3fcf5c4c7e09401a988920c4c709e6f927c8e7c7f` | `sha256:9ad825d66f711592b311549a72b159da8b334eea92d8bde1b60791a4aad27c83` | `sha256:715417443b97f8b5fa100fcadc11739d8c9172a3df1bc7824703d2ba1a9fb167` | `sha256:c03c518030bc4d2feb2d351a8461b6d5320b01115d9256f4e89c540e541a705b` |

The source report recorded Process A and B exit 0, a 13,496-byte checkpoint with digest `sha256:8247714fca714b6b74ac1affca6f0e32823420a4607fbe9eec5ab4fa8902e53e`, and refusal-baseline generation 47 local to B. The installed report recorded A and B exit 0, a 13,496-byte checkpoint with digest `sha256:a2edc5b8006b90f946a8feaa182917aaed2b4d37b25a050df6c9fc24af3bc463`, and refusal-baseline generation 45 local to its B. Both reports record R3 imported before positive work, S2 restoring R2, preserved R3/acknowledgment through restore and pre-rename failure, exact R2 readback before acknowledgment, and the subsequent literal replay returning guest media to R3. Their runtime identities bind the envelope, native format, core/API/behavior and content fields.

## Report references and digests

All paths below are relative to the checkout. Reports contain identities and test observations; raw checkpoint, save, and ROM bytes were not added to tracked files.

| Artifact | SHA-256 |
|---|---|
| `build/check/verification-identity.txt` | `e810c8de328d5e0cc00f0a211bb6860caac05cb851eb10e407d949e1f32a1a7d` |
| `build/check/required-results.tsv` | `4c4040c9c44eb031a59be4f96a86d1c4989a3e21c1198d8e6ee0081b59b9922c` |
| `build/check/ctest-results.junit.xml` | `1281685cb95ab061d9876dc6b3c8a6292c9c4ffaa9d874448c83f432f65452b2` |
| `build/check/ctest-inventory.json` | `8566a505356e3f8b8eec70c7fe42b4887c1b88fb6f160c5f6aa3558a87e2b4d3` |
| `build/check/ctest-process-facts.txt` | `4c00572a39192966c8b9e0ca74fbdb4611650742b6dc9920c23330beec205f4b` |
| `build/check/ctest-output.log` | `f35a92db97c28937b43abe48b78289f42c832ec6ddeefe4e31206c0460992442` |
| `build/check/battery-fresh-process-source-report.txt` | `68ee5327fb4cfd980abf82feb45a4184809b28008dd0ea8036c3a04a8ba92d43` |
| `build/check/relocation-reports/relocate-libfuturo-relocate.H7imAO.txt` | `f55742ffbf2bf0be494fdd8be788e85ec9a6f4fa0220e446e7dd76d1b6fcab39` |
| `build/check/battery-fresh-process-relocation-consumer.log` | `1a81737f913c18d45f87e3cce714e7b21cf0376e6703f19bff8c7133e561762b` |

The canonical identity record binds run `libfuturo-relocate.289ZOm`; the installed battery report has its own relocation identity `libfuturo-relocate.H7imAO`. Its required-result inventory marks both `source_battery_fresh_process_snapshot` and `installed_consumer_battery_fresh_process_snapshot` passed with complete reports and artifact identities. The CTest JUnit and log mark all 40 registered tests passed, including `contract_traceability`, `nesturbator_battery_fresh_process_snapshot`, and `required_result_controls`.

## Limits and environment

This is orderly-close and process-exit evidence on the local macOS arm64 host for the exact source and relocated installed consumers above. It does not qualify abrupt exit, crash, power loss, `fsync`, uncertain post-rename recovery, another build/core/profile/layout/target/architecture, a stable ABI or snapshot format, physical hardware, or a browser runtime. The trusted in-process core and unkeyed integrity digests are not a sandbox or authentication mechanism. No public release, hardware run, CI change, or separate v1.3 gameplay gate was performed.

A restricted-shell canonical attempt in the preceding plan hit macOS AVFAudio component initialization; the unchanged canonical gate passed through the host escalation path in this plan, including `installed_macos_host`. No check was weakened or skipped. No maintainer UAT is required for this plan.
