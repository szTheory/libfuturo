# Debug knowledge base

## AVFAudio component initialization inside the workspace sandbox

- Signature: macOS `host_timing` aborts during `AVAudioPlayerNode` initialization with AVFAudio `required condition is false: comp != nullptr`; CTest exits 8 before later native-host tests.
- Established cause: the workspace execution sandbox boundary. On 2026-11-04, one current-source installed consumer binary and project-generated fixture failed inside, passed outside, failed inside again, then passed three bounded outside repeats with identical sanitized environment variables. The precise denied macOS service was not traced.
- Remedy: run necessary scoped native AVFAudio verification through the authorized outside-sandbox tool path. Keep failed canonical records truthful; do not skip native assertions, increase timeouts to address this abort, or infer a full-suite pass from a focused check.
- Process hygiene: wait for the harness and inspect attributable processes through an allowed route before returning. No attributable processes remained after this investigation.
- Scope: focused `host_timing` evidence only. Phase 9's external stop, `host_audio`, native windows, the canonical route and hosted qualification are separate.
- Evidence and reproducible commands: [resolved session](resolved/avfaudio-host-timing.md).
