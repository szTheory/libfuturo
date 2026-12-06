# Phase 10 hosted qualification

The native Ubuntu acceptance is complete and its temporary AWS access is gone. Hosted qualification builds and tests a commit fetched by GitHub Actions and uses a separate result receipt.

## Publication boundary

GitHub readback identified the public `szTheory/libfuturo` repository and confirmed write access. Public `main` is at `fa1908a9831354cb325f9480be0559d7c5dca687`, a documentation update on top of the original 20-file source export. It does not contain the Linux player, its SDK prerequisites, or the new workflow. The local checkout contains unrelated changes and private planning history. The candidate instead starts from public `main` and adds an explicit SDK/player source projection on `automation/phase10-linux-player`.

The exact local patch, file list and Git bundle are under `build/phase10-hosted-review/`. The candidate changes 37 files and omits local history, private planning and operational artifacts, generated fixtures, and binary payloads. It preserves the existing public main and browser PR. The source snapshot is materially larger than the prior public export, so its publication decision is separate from the existing authority for hosted testing. The selected public branch starts from main independently of the browser draft. The more recent browser branch would reduce the new source diff while adding its unmerged browser scope to the candidate's ancestry.

## Runner and evidence

- `.github/workflows/linux-player.yml` restricts the push trigger to the qualification branch. It verifies the checkout SHA, workflow SHA, and ref before installing build prerequisites, and uses a read-only repository token. Both first-party actions are commit-pinned and declare Node 24. [GitHub runner runtime change](https://github.blog/changelog/2026-09-23-node-20-is-no-longer-available-in-github-actions/)
- `scripts/check-linux-player-hosted.sh` builds the pinned installed SDK on Ubuntu 24.04 x86_64, generates the same fixtures, builds SDL 3.4.20 from its SHA-verified upstream source, installs and relocates the player, and verifies headless operation and saved-data recovery. The receipt binds the SDK, fixtures, consumer, executable, and SDL runtime to the exact run. The prebuilt SDL path for the native qualification retains its strict binary digest.
- The first run uses a branch-scoped push because GitHub requires a workflow to be present on the default branch before manual dispatch. [GitHub event rules](https://docs.github.com/en/actions/reference/workflows-and-actions/events-that-trigger-workflows#workflow_dispatch)

## Local verification

The clean Ubuntu x86_64 container run passed the installed SDK, fixture identity, source-built SDL, player relocation, and headless lifecycle and save checks at commit `486b9a0ea6ff5c347ea2dbfff3ad3a7d13df5b1e`. The publication candidate is `694ccf8dba08e6f424b04788c954a4194b50ee93`. The only tree difference is the workflow's two Node 24 action pins, whose metadata and workflow syntax were checked independently. The bundle was verified, and the test container was removed. The local receipt is in the review directory. GitHub acceptance is still pending.

## Resume

The maintainer reviewed the source-only export and approved publication. The reviewed commit was pushed only to `automation/phase10-linux-player`. GitHub readback matched the branch to that exact SHA, confirmed the baseline `main` remained unchanged, and found the branch-triggered [qualification run](https://github.com/szTheory/libfuturo/actions/runs/47676397077). Compare its SHA, ref, workflow version and receipt before updating QUAL-04. A hosted build can produce different binaries from the earlier native build. Preserve each receipt with its own artifact hashes.

## Hosted result

[Run 47676397077](https://github.com/szTheory/libfuturo/actions/runs/47676397077) passed for `694ccf8dba08e6f424b04788c954a4194b50ee93`. The checkout, workflow and triggering ref matched the approved source. The downloaded ZIP matched GitHub's artifact digest. Its receipt identifies the runner, pinned cores and SDL source, generated fixtures, installed SDK, test consumer and installed player. All nine checks passed, including relocated-player loading and fresh-process save recovery. The native desktop receipt remains separate. [Hosted receipt](evidence/linux-player-hosted.json)

Runner setup and checkout took six seconds, dependency installation took 31 seconds, the build and checks took 63 seconds, and receipt upload took one second. Checkout identity is verified before dependency installation. The timing shows no duplicate build, and this single run gives no measured basis for introducing a cache.
