# Phase 5: Installed Muhtari Session - Discussion Log

> **Audit trail only.** Decisions are captured in 05-CONTEXT.md; this log preserves alternatives and evidence.

**Date:** 2026-11-02
**Phase:** 5-Installed Muhtari Session
**Areas discussed:** Joystick profile; fixture and oracle; indexed video and palette; first-advance timing; package and dependency surface

---

## Joystick profile

| Option | Description | Selected |
|--------|-------------|----------|
| Port 0 only | Narrower fixture and input mask; leaves the second connector unqualified. | |
| Both ports | Same one-button digital joystick on both ports; supports two-player logical input within the one selected device family. | ✓ |

**User's choice:** The maintainer selected all areas and asked the agent to apply the synthesized recommendations. The recommended two-port profile was adopted.
**Notes:** Muhtari accepts two port packets. The existing public input mask has eight bits per port; use bit 0 for Button 1 and bits 4-7 for Up, Down, Left, Right (0xF1 per port, combined mask 0xF1F1). This does not qualify physical controllers or other devices.

---

## Fixture and oracle

| Option | Description | Selected |
|--------|-------------|----------|
| Battery diagnostic only | Lower fixture cost, but cannot prove joystick response and does not write audio registers. | |
| Battery diagnostic plus project-owned joystick/A/V diagnostic | Keeps the permitted save fixture for Phase 6 and adds independent Phase 5 input, indexed-video and non-silent audio evidence. | ✓ |

**User's choice:** Apply the recommendation.
**Notes:** The pinned MIT battery diagnostic exercises HSC/EEPROM progress, not joystick reads. Its manifest supplies a separate fixture commit and SHA-256. Add a small source-owned diagnostic, independently authored expected values, and record source/generator/tool and output identity. Avoid a new runtime dependency or an assembler in the normal SDK dependency graph.

---

## Indexed video and palette

| Option | Description | Selected |
|--------|-------------|----------|
| Raw INDEX8 color numbers | Preserve exact core bytes, explicitly document non-RGB/non-grayscale meaning, and defer presentation. | ✓ |
| Public palette descriptor/table | Enables direct display but adds palette ownership, color-space/version semantics, notices and tests without a scoped renderer. | |

**User's choice:** Apply the recommendation.
**Notes:** The core's installed C API provides indexed bytes; its separate host palette helper is not part of that package and has additional MIT/BSD-3-Clause and MAME provenance. Revisit only when a rendering consumer is in scope.

---

## Timing and input semantics

| Option | Description | Selected |
|--------|-------------|----------|
| Treat every advance as a full-duration frame | Simple, but misstates the source's first post-load interval. | |
| Report steady-state cadence and document the partial first advance | Preserves source behavior and keeps frame work separate from elapsed time. | ✓ |

**User's choice:** Apply the recommendation.
**Notes:** NTSC steady-state cadence is 39,375,000/656,711 fps. The first loaded advance is 8,190 ticks/54 audio samples with a partial raster; steady advances are 119,402 ticks and 800 or 801 samples. Input at advance start is truthful: the initial extended packet applies before the first opcode; later updates latch at the next steady VBLANK start. No tick-duration API is added.

---

## Package and dependency surface

| Option | Description | Selected |
|--------|-------------|----------|
| Muhtari is unconditional in the base installed package | Simpler single package, but all base consumers inherit the dependency. | |
| Opt-in Muhtari-enabled package | Preserves the accepted optional base dependency boundary and still qualifies a relocated consumer. | ✓ |

**User's choice:** Apply the recommendation.
**Notes:** Validate the full public source pin and clean checkout. Because nested Muhtari CMake may not install its package, libfuturo owns the required opt-in install/export and relocated-consumer proof.

---

## Fan-out and research

The maintainer requested relevant product, API, core, rendering, verification, packaging, security and maintenance perspectives; reputable primary sources; an adversarial pass; and adoption of the converged recommendations within the approved phase. Independent reviews and source inspection converged on the choices above. Facts are source-observed; the source pin and fixture remain unexecuted qualification candidates.

Primary references: [pinned Muhtari API](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/include/muhtari.h), [pinned embedding docs](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/docs/embedding.md), [frame source](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/src/frame.c), [input latch source](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/src/ports.c), [battery source](https://github.com/szTheory/muhtari/blob/4642ded6d026f456acf798a43efb081b76987018/tests/diag/battery.s), [fixture manifest](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/tests/roms/manifest.txt), and [palette helper](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/host/palette.c).

## the agent's Discretion

Use the smallest maintainable CMake target and fixture-generation approach that preserves optionality and exact reproducibility. Do not add a production/runtime dependency or UI/rendering surface.

## Deferred Ideas

Palette lookup/rendering, native or browser host, snapshots, other regions/controllers, stable API/ABI promises, independent plugin loading, hosted CI, hardware qualification, publication and software release remain deferred under the approved roadmap.
