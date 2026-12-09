# Phase 1 Security Review

**Status: passed for the implemented PAL host behavior.** The review found no
open in-scope security findings. Four implementation threats were examined;
the documented trusted in-process core boundary remains accepted.

## Evidence reviewed

- Phase 1 plans, summaries, and the current PAL host implementation.
- `LFContentReader.m` checks the opened file type and size, reads only the
  bounded content, checks for excess bytes, and rechecks file metadata.
- `LFHostSession.m` validates the supported profile fields, checks frame-size
  arithmetic before allocation, filters input at the core boundary, and orders
  audio drain before instance and buffer teardown.
- PAL session, audio callback-drain, supported-control, visible-view, and
  close/quit lifecycle checks passed in the bounded macOS test run recorded in
  the Phase 1 validation artifact.
- No dependencies were added. The diagnostic fixture is generated into the
  ignored build tree and is not bundled as game content.

## Threat dispositions

| Threat | Severity | Status | Evidence and disposition |
|---|---:|---|---|
| Oversized, non-regular, or changing content bypasses the input bound | High | Mitigated | `src/macos-host/LFContentReader.m:121` validates file type and size, bounds the read, checks for extra bytes, and rechecks metadata. |
| Profile metadata causes oversized allocation or arithmetic overflow | High | Mitigated | `src/macos-host/LFHostSession.m:312` requires supported metadata; `:885` checks frame-size multiplication before allocation. |
| Unsupported PAL Button 2 or Reset input reaches the core | Medium | Mitigated | `src/macos-host/LFInputState.m:99` masks keyboard input; `src/macos-host/LFHostSession.m:402` masks again at the core boundary and only injects Reset for a supporting profile. |
| Audio teardown releases storage while callbacks remain active | High | Mitigated | `src/macos-host/LFAudioOutput.m:575` waits for pending and in-flight callbacks before reconciliation; `src/macos-host/LFHostSession.m:1064` destroys the instance and frees buffers after teardown. The PAL maximum-size callback-drain test passed. |

## Security boundary and remaining qualification

Muhtari is a trusted in-process native library. A faulty core can crash or
corrupt its host; crash isolation is deferred by the accepted architecture.
This review does not establish exact API 8 source identity or relocated
package qualification. The canonical route invokes Git and remains unrun under
the maintainer's no-Git boundary; cached metadata is not independent source
qualification. Keep the Phase 2 qualification and release gates closed until
that evidence is available.

No formal threat-model block was present in the Phase 1 plans. No Git command,
hosted CI, release, or sibling-repository operation was performed.
