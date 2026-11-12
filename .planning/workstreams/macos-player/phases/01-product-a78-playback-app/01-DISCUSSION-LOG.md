# Phase 1 Discussion Log

**Date:** 2026-11-12  
**Mode:** Autonomous recommendation pass, per maintainer's rolling-progress instruction.

## Inputs

- Maintainer selected Atari 7800 A78 as the first dogfood target.
- Maintainer asked for bounded multi-angle research, recommendations followed without routine approval loops, automated verification and ongoing independent progress.
- Existing workstream scope already fixes one profile (`muhtari-ntsc-v1`), caller-owned content, no extra dependencies, and a gated release/install.

## Fan-out findings

- `gsd-assumptions-analyzer`: current app entry mixes product UI and test controls; test-only seams include constructor observers/allocators and reader/profile injection, not just CLI flags. Preserve bounded reads, input focus release, frame sampling, real view output and serialized cleanup.
- `gsd-advisor-researcher`: preferred architecture is one product-owned shared host implementation with separate test drivers. A conditional macro is acceptable only as a temporary extraction aid with binary-level absence checks; duplicating the app or shipping its test harness weakens parity and safety.
- `gsd-phase-researcher`: CMake already supports a macOS bundle and system frameworks cover this scope. No third-party runtime dependency is needed. Remaining implementation choices were whether to retain `--content` and how to automate app-level observation.
- Adversarial synthesis: keeping `--content` would simplify a product-bundle smoke but exposes a private file path in argv and is unnecessary for a GUI dogfood app. Picker-only is the recommended product surface; test controls stay outside the bundle, and deterministic shared-path checks plus external picker automation cover the important seams.

## Decisions recorded

- Use a picker-only product app; no `--content` option in the shipped executable.
- Extract one product-owned host implementation shared by the app and test targets; test hooks and evidence controls remain test-only.
- Preserve established content, input, video, audio, lifecycle, privacy and release boundaries; no new framework or dependency.
- Continue with local phase implementation and agent-run evidence. The phase does not publish or install a development build.

See [01-CONTEXT.md](01-CONTEXT.md) for the decisions consumed by planning and [01-RESEARCH.md](01-RESEARCH.md) for evidence and alternatives.
