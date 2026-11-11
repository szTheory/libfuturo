# Phase 16 hosted Linux gate

**Status:** pending; no applicable run was triggered.

Plan 16-04 requires the full `./scripts/check-muhtari-api8.sh` run on an actual
Ubuntu 24.04 x86_64 GitHub runner, bound to the exact final LibFuturo source,
workflow, job, source/installed reports, and artifacts. Local macOS and
ARM-host Docker evidence cannot close CI-01.

## Read-only route discovery

- This checkout has no configured Git remote.
- The authenticated GitHub connection resolves the project as
  [`szTheory/libfuturo`](https://github.com/szTheory/libfuturo), but exact
  source commit `079499f3a506f26fcb3a38e16e08ff252e174b19` is not in that
  repository (GitHub returned “No commit found for SHA”). Branch searches for
  `machine-state`, `api8`, and `linux` returned no matching branch.
- The only open PR is the draft
  [#1, “Qualify browser host on Linux and macOS”](https://github.com/szTheory/libfuturo/pull/1),
  at browser-host head `51a639c2e0e1cfa2c166d7ba002b9597a453c1a0`. It is a
  different milestone and source candidate. The required
  `.github/workflows/muhtari-api8-linux.yml` file is absent from both the
  repository default branch and that PR branch.
- The workflow and its structural controls exist locally and pass their
  contract checks, but there is no matching published ref from which to run
  them. No unrelated workflow result can prove this route.

## Next actor

The project maintainer must establish the intended remote branch/PR mapping for
the current machine-state source before this hosted gate can run. Once that
exact source ref and workflow are available, the agent can trigger one run,
inspect the run and reports, and update CI-01. No maintainer-run UAT is needed.

Until the source/ref mapping changes, keep CI-01 and Plan 16-04 pending and do
not repeat unchanged GitHub discovery. This gate is local to machine-state
v1.9; continue independent LibFuturo roadmap work in other workstreams.
