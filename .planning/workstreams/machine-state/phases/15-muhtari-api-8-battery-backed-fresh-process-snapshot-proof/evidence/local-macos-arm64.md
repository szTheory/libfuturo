# Local macOS arm64 evidence

## Scope and environment

Final local qualification was run on Darwin arm64, macOS 26.6.2, Apple clang 21.0.0, CMake/CTest 4.4.3, and the macOS 26.5 SDK. The worktree was dirty during both final commands; each report below binds its own source commit and worktree fingerprint. The same source and test bytes were subsequently committed in `8625534` and `5ef40cb`; later changes in this closeout are planning records only.

No hosted CI, hardware, other target, upstream or sibling-project operation, publication, or release was used. Fixtures are generated project-owned test content. This record contains metadata and hashes only, not save or checkpoint bytes.

## API 8 source and relocated installed routes

`./scripts/check-muhtari-api8.sh` passed in full qualification mode. Run `api8-20261109T032021Z-36597` produced separate passing source and moved-prefix installed reports. The source CTest suite passed 12/12 in 41 seconds; the moved installed consumer suite passed 6/6 in 2.64 seconds. The production validator accepted both required route rows independently.

Both reports bind source commit `d173aacfe23c31005feccd92ccfaf28b74e8fa8b`, source worktree fingerprint `sha256:7b52653c62286a5ed927e3a7a98cec112a26ed63ce1bf6855996ae78a9b534d0`, build fingerprint `sha256:471bb3b5cd2b7be08074eaab5471f288c66c955d0e7113bbf62bd0002798eaee`, Muhtari v0.11.1/source `d58f125297c4d63a7a8108112a5eafff6f53a76a`, API 8/ABI 1, behavior revision 6, state format 1, profile `muhtari-ntsc-v2`, and configuration `muhtari-ntsc-battery-diagnostic` with no effective options.

| Route | Report and SHA-256 | LibFuturo archive | Consumer executable | Checkpoint |
| --- | --- | --- | --- | --- |
| Source | `source-route.report` — `f60bd8983be16f962559b2dd61dcf64eed016f838ac0c6702a8cd447fcfcac92` | `622617e6062134e8ffa8f4c858b45349a7da0bae16de758093c58cb4d034cbbe` | `94f8686aadd60fbe11fd643c4a61a81cc9f43e376fa8bd3b1aaf7e67abe09b75` | 46,204 bytes; `adcbcc3aa6bbb3dd598a7c1a881487910e6b10e38f6f72b5c1a16ed1a44a984b` |
| Moved installed package | `installed-route.report` — `f439ca76a09f67b6bb91a63c484f5b26dbe697f17471c389e99841c33e2f7fc7` | `e60650b7ebcb8a3dd002e53e822f8ecd8d6fb43738ea3cd36f83ffb871946351` | `da3eedc7f04e882c4bcf6c84904fd44aa937920cde0e218e8a632004e12422d6` | 46,204 bytes; `1d2a8fa79304e5c2d08253315d03ae0981da2bc3fe694098ce668e507029220b` |

Reports and identity sidecars are under `build/muhtari-api8/evidence/api8-20261109T032021Z-36597/`. The generated A78 fixture is 16,512 bytes with SHA-256 `136cbead3da4bde24ea23acf36eb8daacced88074bbe021888aa4e17d987195e`. Both public routes captured R2 at frame 2 while a SaveKey write was pending, then replayed at R3/frame 3 after publication, with SaveKey offset 2051. The independent output oracle checked video, audio, and the full battery span. Each route has its own checkpoint identity.

The API 8 envelope is version 2 with a 416-byte header. Its SHA-256 covers header metadata, including instance identity and load epoch, so mutated metadata is rejected before native restore. This digest detects corruption and identity mismatch; it is not authentication. The fixture, lifecycle, refusal-preservation, save custody, and package identity assertions passed through both source and moved installed consumers.

## API 7 and default-off regression

The unchanged `./scripts/check.sh` passed after the final source/header changes: CTest passed 40/40 in 168.10 seconds, and the outer validator passed all 51 required result rows. The required-results file records the hosted profile as unsupported separately; this does not claim hosted qualification.

The canonical identity is `build/check/verification-identity.txt` (SHA-256 `d15ef0c14bc91378ee719f2bd05559aafa94d40eecd292dc50013116ac1f52fb`), run `libfuturo-relocate.EZOmtH`, source commit `d173aacfe23c31005feccd92ccfaf28b74e8fa8b`, and source worktree fingerprint `sha256:563252011a4009c46a0f49b0c68fa150ab4ec90e4211da4f9fc48858c42d4809`. CTest output SHA-256 is `9cb83933553353acb3e6c7afe172941af2c62b9588d4ff6228b0711a7b023ed7`; the 51/51 required-results file SHA-256 is `8dc2bf7368b195a0f67c89ac43ef08425e56380b407fed3a3bffe406f654b266`. Relocated save/restart, snapshot, battery snapshot, fresh-process, and native host result references are listed in that ledger and its relocation reports.

During earlier attempts, the installed native audio smoke raced AVFAudio startup and the separate battery fresh-process load-refusal stage exceeded its 30-second bound. The audio harness now waits for a valid output render-time sample after engine start and records Objective-C exceptions as failures; the measured load stage bound is 60 seconds. The final unchanged canonical command passed without skipping or weakening either route. A separate earlier process-tree cleanup readiness failure was investigated; its worker exited with no orphan, and both the isolated rerun and final full-suite run passed.

## Review and security

The final standard-depth code review covered 27 source and test files and found no open findings. The plan-authored ASVS level 1 threat register records 22 threats closed, with the documented low accepted risk that snapshot checksums are not authentication. No dependency was added; the implementation uses the existing project SHA-256 helper.

## Limits

The result qualifies only the named API 8 profile and generated fixture, plus the preserved API 7 regression route, on local macOS arm64. It establishes successful checkpoint close, orderly process exit, and fresh-process reopen. It does not establish crash or abrupt-exit recovery, `fsync` or power-loss durability, post-rename uncertain-readback recovery, authenticated snapshots, a stable API/ABI/state format, cross-build portability, another target/profile/core, hardware behavior, hosted CI, or release readiness. No user-run UAT remains for these agent-verifiable criteria.
