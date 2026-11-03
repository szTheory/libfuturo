# Phase 08 AVFAudio API Coverage

This matrix covers the AVFAudio surface used to deliver the selected Muhtari profile's generated PCM through the relocated macOS host. Plan 08-01 implements the live path and native smoke result; Plan 08-02 adds deterministic pool/manual-render coverage and binds the smoke result to identity-bound installed-consumer evidence. It does not claim full AVFAudio coverage.

| capability | decision | reason |
|---|---|---|
| PlayerNode attach and engine graph connection | INTEGRATE | The host needs an AVAudioPlayerNode connected through the engine mixer to the active output node. |
| Native-endian signed-16 mono interleaved 48 kHz source format | INTEGRATE | This is the exact Muhtari PCM contract delivered by HOST-05. |
| Scheduled-buffer ordering and actual frame lengths | INTEGRATE | The owner queue must copy 54/800/801 produced samples and schedule each whole packet in order. |
| Buffer completion callbacks and generation-tagged slot retirement | INTEGRATE | Bounded completion accounting is required to reuse fixed pool slots and keep storage alive through shutdown. |
| Engine and PlayerNode start, stop, and close behavior | INTEGRATE | Live delivery and safe active-session teardown require explicit start and separate stop operations. |
| Active output-node hardware format | INTEGRATE | The live smoke must establish a nonzero active system output format before qualifying HOST-05. |
| AVAudioEngine manual rendering | INTEGRATE | Offline rendering provides deterministic sample ordering and source-format regression coverage, but cannot qualify live output. |
| Audio input capture | OPT-OUT | HOST-05 only delivers core-generated output; recording or microphone input is outside this host phase. |
| Audio effects, spatialization, and mixing controls | OPT-OUT | The accepted output path is direct mono PCM delivery without user-facing processing controls. |
| Device selection and route management | OPT-OUT | The phase uses the current macOS system output route and does not add device-selection behavior. |
| Physical speaker, loopback, or listening-quality qualification | OPT-OUT | Framework playback and active output format do not establish audibility; physical and loopback checks are explicitly outside scope. |
