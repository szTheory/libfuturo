# Phase 14 Plan 02 Code Review Disposition

Review: [REVIEW.md](REVIEW.md) (2026-12-09T00:34:23Z)

| Finding | Severity | Disposition | Resolution evidence |
|---|---|---|---|
| CR-01 | critical | fixed | An incomplete capture over 15 s is trimmed to the in-limit event prefix, and only frames linked to retained `frame-output`/`render-completed` events are published (`src/macos-host/LFHostApplication.m:1804-1863`). The validator rejects any over-limit stream, complete or incomplete (`tests/installed-macos-host/replay_evidence.py:324-326`). |
| WR-01 | warning | fixed | The next `advance-started` requires the prior advance to have both `advance-completed` and `frame-output` (`replay_evidence.py:295-302`); negative control at `test_replay_evidence.py:871-923`. |
| WR-02 | warning | fixed | PNG inflate is bounded and rejects trailing, truncated, and expanded streams (`replay_evidence.py:173-185`); controls at `test_replay_evidence.py:937-958`. |
| WR-03 | warning | fixed | Replay capture and shutdown snapshots read/write under `@synchronized(self)` (`LFHostApplication.m:1888-1902`, `1964-1966`, `3559-3563`). |
| WR-04 | warning | fixed | Same lifecycle guard requires both prior events; the new control places the next start between `advance-completed` and `frame-output` and expects `event-lifecycle-overlap`. |
| CR-02 | critical | fixed | Native CI now runs `LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES=1 ./scripts/check-macos-player.sh --build` before the replay step (`.github/workflows/native.yml`). `check_replay_workflow.rb` asserts the prerequisite and rejects a missing or non-experimental build with two new negative controls (15 total). A clean local build measured 80 s, within the retained 20-minute job timeout. |
| WR-05 | warning | deferred (non-blocking) | The producer-side trim runs only on a >15 s overrun; the integration exercises the publish path but not that branch. The validator-side duration bound is covered, and the failure-bundle controls pass. Follow-up: extract the trim into a pure helper and add a focused control when the shared host test source is next edited. |
| IN-01 | info | fixed | `docs/native-macos-host.md` now states that an over-limit incomplete capture is published as its in-limit event prefix with only linked frames. |

## Verification after disposition

- `python3 -B tests/installed-macos-host/test_replay_evidence.py` — 55/55 pass.
- `/usr/bin/ruby tests/installed-macos-host/check_replay_workflow.rb .github/workflows/native.yml .github/workflows/linux-player.yml` — pass, 15 negative controls.
- `./scripts/check-macos-player.sh --docs` — pass.
- `actionlint .github/workflows/native.yml`, `git diff --check` — pass.
- Canonical replay integration (unsandboxed) — pass.

## Shared-tree note

The canonical experimental build's CTest run reports three failures (`host_tracer`, `host_dmg_session`, `host_nes_session`). Those tests build from `tests/installed-macos-host/LFHostTests.m`, which carries large uncommitted changes from another workstream; the file is not part of Phase 14's changed set or mapped checks. This is not attributed to Phase 14 and must be resolved by its owning workstream before the tree is cleaned.
