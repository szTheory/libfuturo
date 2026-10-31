# Local public source candidate review

**Status:** Prepared for maintainer review only. This tree has not been uploaded,
licensed publicly, or activated for hosted CI.

## Exact candidate

- Workspace-local tree: `build/public-candidate/repo/` (ignored build output; see this checkout, not the public package)
- Staged Git tree: `8ee3f3cff9a3bb08d77c04c96165b53d0668f28a`
- Contents: 20 files, 3,222 lines, including the proposed Apache-2.0 `LICENSE`
- Git history: none imported; the candidate is an initial source-only tree with
  no commit yet.
- License source: canonical Apache License 2.0 text from the Apache Software
  Foundation, <https://www.apache.org/licenses/LICENSE-2.0.txt>. Its use here
  remains a proposal pending maintainer approval.

## Included files

```text
.github/workflows/native.yml
.gitignore
CMakeLists.txt
LICENSE
README.md
cmake/CheckWorkflow.cmake
cmake/ExpectOracleFailure.cmake
cmake/NesturbatorProbe.cmake
docs/ci-activation.md
docs/development.md
docs/nesturbator-seams.md
docs/synthetic-profile.md
examples/synthetic/main.c
include/libfuturo/libfuturo.h
scripts/check.sh
src/synthetic.c
tests/nesturbator_probe.c
tests/synthetic_boundaries.c
tests/synthetic_oracle.h
tests/synthetic_session.c
```

## Exclusions and rights boundary

The candidate excludes `.planning/`, `AGENTS.md`, `START-HERE.md`,
`docs/bootstrap/`, `docs/research/`, the full source repository history, and
build outputs. This removes internal account evidence, stale planning material,
and the historical workstation-path disclosures from the publication tree.
The private account review remains in `.planning/phases/01-executable-synthetic-session/01-05-SUMMARY.md`.

The candidate contains libfuturo's authored source, tests, build configuration,
and user-facing documentation. `docs/nesturbator-seams.md` records the exact
Nesturbator source pin and its MIT license. No Nesturbator source or fixture is
vendored in this tree; the canonical check fetches that public dependency into
an ignored build directory. The project license is therefore proposed only for
this candidate and is not present on the main checkout.

## Checks on this exact tree

- `./scripts/check.sh`: passed on macOS 26.6.2 arm64 with Apple Clang 21.0.0.21000101, CMake/CTest 4.4.3.
- All five required CTests passed; CTest total time was 0.44 seconds. The final configure/build/check command took
  2.65 seconds with the exact dependency pin already populated.
- Workflow contract accepted the authored manual-only configuration and
  rejected the three extra-event-key negative controls.
- `git diff --cached --check`: passed.
- Markdown relative-link scan: no missing local targets.
- Staged-tree scan found no `/Users/` paths, `.planning` references, common
  GitHub/AWS token formats, or private-key headers.

This is source-tree verification only. It does not imply a hosted result,
installation qualification, or a grant of the proposed license. Before any
publication, recheck the absent `szTheory/libfuturo` destination and public
visibility, record the maintainer's approval of the exact contents/license and
one manual run, and publish only this staged tree.
