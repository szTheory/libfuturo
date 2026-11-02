# Local public source candidate review

**Review-time status:** Prepared for maintainer review before approval. The
approved tree was subsequently published; the public run and follow-up evidence
commit are recorded in `01-05-SUMMARY.md` and `docs/ci-activation.md`.

## Exact candidate

- Workspace-local tree: `build/public-candidate/repo/` (ignored build output; see this checkout, not the public package)
- Staged Git tree: `8ee3f3cff9a3bb08d77c04c96165b53d0668f28a`
- Initial public commit: `c11145bb5b4197c5a65ef8cc570f1eededdd7ea4`
- Follow-up hosted-evidence docs commit: `fa1908a` (same 20-file package)
- Contents: 20 files, 3,222 lines, including the proposed Apache-2.0 `LICENSE`
- Git history: none imported; the public repository begins with the approved
  source-only commit above.
- License source: canonical Apache License 2.0 text from the Apache Software
  Foundation, <https://www.apache.org/licenses/LICENSE-2.0.txt>. The maintainer
  approved its application to this candidate before publication.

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
an ignored build directory. The approved Apache-2.0 text is now also present in
the private main checkout.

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

The approved initial source-tree commit was published and passed the one
manual hosted run described in the private Phase 01 summary. The follow-up
documentation commit records that result. This does not qualify installation,
relocation, or deferred real-core behavior.
