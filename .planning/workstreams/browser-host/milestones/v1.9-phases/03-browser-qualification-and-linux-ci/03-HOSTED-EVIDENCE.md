---
phase: 03-browser-qualification-and-linux-ci
candidate: 51a639c2e0e1cfa2c166d7ba002b9597a453c1a0
source_tree: 665c6e7a0e5e002b321687e9a774e78755a8d9b9
status: passed
verified: 2026-11-10
---

# Phase 3 exact-source local and hosted evidence

The clean candidate `51a639c2e0e1cfa2c166d7ba002b9597a453c1a0` passed the canonical local browser and native commands and both recurring hosted routes on their first attempts. It is published on the existing project-owned draft PR branch. The PR is still open, draft and unmerged.

## Candidate and source identity

| Field | Observed value |
|---|---|
| Candidate branch | `automation/phase3-browser-host` |
| Candidate commit | `51a639c2e0e1cfa2c166d7ba002b9597a453c1a0` |
| Candidate source tree | `665c6e7a0e5e002b321687e9a774e78755a8d9b9` |
| PR | [#1](https://github.com/szTheory/libfuturo/pull/1), base `main` at `fa1908a9831354cb325f9480be0559d7c5dca687` |
| PR test-merge commit | `1929fb105f3f5ec02d4d31f0918c4651c54d9b22` |
| PR status at validation | Open, draft, mergeable, unmerged |

The local browser route classified the source as `archived-head`. The hosted run bound the candidate head from Actions metadata and the executed merge commit from the PR API to the same report and source tree.

## Local acceptance

- `./scripts/check-browser-package.sh` — passed from the clean committed source. The actual aggregate passed `node tests/browser/qualification.mjs --validate`; all seven pinned Chrome for Testing 157.0.8103.50 scenarios passed on attempt 1 against the relocated installed consumer. Local aggregate SHA-256: `abc027be7239a2a0cdf04a003b29145c1328f5490004811ad4ddfa75ea6c4d96`.
- `./scripts/check.sh` — passed on local macOS arm64. All 40 CTests and 51 required result rows passed, including relocated installed-consumer and fresh-process routes. CTest elapsed 314.02 seconds. The isolated `nesturbator_oracle_negative_control` passed in 9.76 seconds after its timeout fix.
- `git diff --check` — passed; the isolated candidate worktree was clean after qualification.

The browser report binds Muhtari v0.11.1/API 8, `muhtari-ntsc-v2`, `muhtari-ntsc-battery-diagnostic`, the generated 16,512-byte A78 fixture, the digest-pinned Emscripten 7.0.0 Linux/amd64 image, relocated package and consumer artifacts, and the pinned Chrome archive. It does not read or persist fixture bytes in the report.

## Hosted acceptance

| Route | Run and job | First-attempt result | Timing observations |
|---|---|---|---|
| Linux browser | [run 42910520359](https://github.com/szTheory/libfuturo/actions/runs/42910520359), job `130159658394` | Success; all seven report scenarios pass | Queue 3s; checkout 1s; canonical step 134s; job 139s |
| macOS arm64 native | [run 42910520712](https://github.com/szTheory/libfuturo/actions/runs/42910520712), job `130159661588` | Success; canonical `./scripts/check.sh` step passes | Queue 4s; checkout 4s; canonical step 467s; job 480s |

Both runs used candidate head `51a639c2e0e1cfa2c166d7ba002b9597a453c1a0`, `run_attempt=1`, and the same PR head/base/test-merge identity. The browser report's executed source was merge commit `1929fb105f3f5ec02d4d31f0918c4651c54d9b22`, source tree `665c6e7a0e5e002b321687e9a774e78755a8d9b9`, and aggregate SHA-256 `d312f880176fea5d50117a74ac836f81b0db9e931a1a3e6d4bf8d7f5dbd00863`. The saved API/PR/report evidence passed `node tests/browser/hosted-evidence.mjs --validate` with both routes present.

Hosted browser execution used the GitHub Actions Linux x64 runner and an Ubuntu 24.04.5 x86_64 container. The image was the digest-pinned Emscripten SDK 7.0.0 image and the Chrome archive digest matched the pinned browser. These identities remain distinct from the local macOS arm64 runner and its emulated Linux/amd64 container.

## Prior failure and fix

The first hosted native run on candidate `0526cdd` failed in `nesturbator_oracle_negative_control`: its deliberately incorrect video oracle did not match, so the test correctly continued through the bounded 120-frame loop, but its child process was killed by a 10-second timeout on the slower hosted runner. The assertion was not weakened and the failed run was not retried. Candidate `51a639c` raises the child timeout to 25 seconds and the outer CTest timeout to 60 seconds. The focused control, full local native route, and first hosted native attempt on the new candidate all passed.

## CI efficiency review

Hosted queue and checkout time were 3–4 seconds and 1–4 seconds. The required canonical browser/native commands dominate execution. The browser route's validated timing report measured 132.68 seconds total on hosted Linux; package configure/build/relocation and consumer configure/build took 3.66/3.51/1.61/0.52/1.33 seconds, browser setup 20.49 seconds, and serial scenario execution 46.86 seconds. These intervals are nested inside Docker execution and are not added again to the workflow step.

The final hosted browser aggregate records `sdk_image: miss`, `browser_archive: downloaded`, and `apt_packages: not-claimed-unverified`. Its outer source/image setup interval was 44.25 seconds and browser setup was 20.49 seconds. These are real setup costs, but the evidence does not separate image-pull time from other outer setup or browser download time from package installation and extraction. A persistent hosted cache could help, but its net savings and recurring cost are not measured here. No cache, sharding, extra concurrency, or dependency change was added; keep the digest checks and revisit a cache only with a timed comparison on the same runner profile.

## Limits

- Branch-protection enforcement remains unverified: the connected GitHub access cannot read the required administration endpoint. A successful run proves that this job executed and passed, not that the repository enforces it for every merge.
- Browser runtime apt packages are installed but not pinned as a complete lockfile; the pinned SDK image and browser archive identities are exact.
- Evidence covers one Muhtari API 8 profile, one generated fixture, one pinned Chromium build and the named Linux/macOS runner routes. It does not establish hardware speaker output, other browsers/platforms, stable ABI/state-format policy, release readiness, or additional core compatibility.
- No software release was created. The PR remains draft and unmerged.

The `github-workflows` skill's preferred `scripts/ci_monitor.cjs` was absent from this checkout, so the connected GitHub API workflow tools were used for run, job, step, PR and decoded-log evidence. No CI-monitor dependency was added.
