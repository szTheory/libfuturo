# API Coverage — Nesturbator v0.1.15 package consumer

> Coverage is limited to the accepted `nesturbator-ntsc-v1` package-consumer path in Phase 11. It does not add backend operations to LibFuturo's public API.

| capability | decision | reason |
|---|---|---|
| Pin and verify the exact macOS arm64 release package | INTEGRATE | |
| Inspect the exact package profile and media contract | INTEGRATE | |
| Load generated NROM and execute frames through the public consumer | INTEGRATE | |
| Verify the resulting video and audio output | INTEGRATE | |
| Relocate the installed consumer and reject stale paths or wrong package identity | INTEGRATE | |
| Check and record an applicable artifact attestation | INTEGRATE | Verify if available; absence does not qualify provenance or block this experiment. |
| App keyboard controls and macOS playback presentation | OPT-OUT | Planned for Phase 12. |
| Persistent saves, snapshots, rewind, or cross-core state | OPT-OUT | Explicitly outside v1.4. |
| Broad board, title, or profile compatibility | OPT-OUT | This phase proves one generated NROM path only. |
| Linux, Windows, or browser consumers | OPT-OUT | This milestone qualifies local macOS arm64 only. |
| Formal NES support or release provenance claim | OPT-OUT | v0.1.15 has no release-bound receipt; formal support remains separately gated. |
