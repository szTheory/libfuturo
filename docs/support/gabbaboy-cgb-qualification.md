# GabbaBoy CGB qualification evidence

> Historical results, measured on the pin named below. Not re-run on GabbaBoy v0.5.0
> (`c2a3238`); see [core pins](../core-pins.md) for the current pin.

These are historical local macOS arm64 results for LibFuturo's public source and relocated installed consumers. All rows use generated fixtures and the GabbaBoy v0.3.0 core at `a3f3390451f9a893aa47475f15a722ada86daaa6`. The [CGB support record](gabbaboy-cgb-v1.md) defines the support scope, and the [fixture record](../../tests/fixtures/gabbaboy/README.md) identifies the fixture recipes and oracles.

## Phase 5 CGB playback

The focused host preflight and relocated consumer passed for the current-baseline CGB playback route. This evidence covers generated native-CGB and DMG-compatibility playback. Battery persistence was qualified separately.

## Phase 6 CGB MBC5 persistence

The source and relocated installed consumers passed the generated native-CGB MBC5 battery-save and fresh-process restore checks. The canonical source commit was `74afa7daa9b46fd1b8b9729b0925c0e1f30f00e5`. The generated fixture SHA-256 was `0ae72990f785d63a4f7723edcf6c7c3833c7ffb2c4d1cf72a60c75a393537808`.

## Phase 7 CGB MBC1 persistence

The integration follow-up passed the canonical source and relocated installed consumer checks, including the generated native-CGB MBC1 save and fresh-process restore. The canonical validator accepted all 103 required results. The separate Muhtari API 8 source and installed compatibility route also passed. The tested source commit was `2f9c97c954a9c8489fc5ba59ba5b145ba38a7fea` and the generated CGB MBC1 fixture SHA-256 was `650f7d8d7782862ea07db1bcdf0c4c48ca72c096051af3d8ef51f266473d4fc2`.
