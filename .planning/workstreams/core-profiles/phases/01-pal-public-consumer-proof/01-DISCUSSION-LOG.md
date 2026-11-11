# Phase 1 Discussion Log: PAL Public Consumer Proof

**Date:** 2026-11-11  
**Mode:** Autonomous recommendation pass (`--auto`); accepted recommendations were recorded without an acknowledgment loop, per the maintainer's standing direction.

## Evidence reviewed

- The v1.0 milestone context, primary-source research, seven requirements and two-phase roadmap.
- The current Muhtari adapter, profile dispatcher, API 8 source/installed consumer suites, generated fixture helper, relocation scripts and canonical check commands.
- A code-backed assumptions audit and an independent implementation-pattern map focused on profile identity, PAL output/timing, negative controls and installed-consumer evidence.

## Recommendations considered and selected

| Area | Selected recommendation | Alternatives and tradeoff |
|---|---|---|
| Profile identity | Separate PAL ID/default configuration; route profile identity through all internal operations; preserve NTSC/API 7 selectors. | Editing NTSC constants or reporting PAL metadata without changing instance behavior would be smaller but incorrect; a second adapter would duplicate ownership and validation logic. |
| PAL oracle | Use pinned v0.12.0 and a generated fixture with literal video/PCM, first partial interval, and successive 961/962 sample intervals. | Metadata-only or one-frame checks are cheaper but cannot catch cadence carry or output-size errors. Upstream hashes for different content do not serve as this oracle. |
| Refusal/evidence | Reuse one public consumer oracle in source and relocated installed routes; prove pre-progress refusal, failed-load preservation, snapshot refusal and exact evidence identity. Keep API 7 and NTSC snapshot regressions. | Source-only tests could miss package relocation errors; a duplicate installed-only test harness would add cost and risk divergent assertions. |

## Adversarial findings

- Instance creation currently receives no selected profile identity; merely adding a PAL profile descriptor risks the consumer reporting PAL while the created session remains NTSC.
- Configuration resolution currently has no profile argument, so a PAL session must explicitly reject NTSC battery/snapshot configuration.
- PAL dimensions/audio capacity must be applied consistently to reported metadata, allocated storage, native validation and public output spans.
- The independent oracle must cover the initial partial interval and both fractional sample counts; an API-level metadata match is insufficient.
- Existing API 8 snapshot tests and API 7's unavailable-PAL negative control are valuable regressions and should remain intact.

No unresolved product choice or extra upstream research need was found. Deriving the exact oracle against the pinned release is implementation work, not a user decision.
