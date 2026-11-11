---
phase: quick-261111-lkt
plan: "01"
type: execute
wave: 1
depends_on: []
files_modified:
  - scripts/source-worktree-fingerprint.sh
  - scripts/check-muhtari-api8.sh
  - tests/installed-consumer/relocate-muhtari-api8.sh
  - tests/muhtari_api8_source_fingerprint_controls.sh
  - CMakeLists.txt
autonomous: true
requirements:
  - CONS-01
estimate:
  tokens: 4500
  raw_tokens: 9000
  tasks: 1
  confidence: med
must_haves:
  truths:
    - API8 source and relocated-installed reports fingerprint the same complete set of tracked and untracked build inputs under CMakeLists.txt, cmake/, src/, include/, scripts/, and tests/.
    - A content change to a tracked in-scope source file and the addition of an untracked in-scope source file each produce a different worktree fingerprint.
    - Route evidence contains digests and path metadata only; source file contents are never written to the evidence report or helper output.
    - The existing API8 route, report shape, source/install identity checks, dependency surface, and CI job inventory remain intact.
  artifacts:
    - path: scripts/source-worktree-fingerprint.sh
      provides: Shared deterministic, fail-closed SHA-256 function for API8 source-tree inputs.
    - path: tests/muhtari_api8_source_fingerprint_controls.sh
      provides: Temporary-repository controls for tracked and untracked source changes and digest-only output.
    - path: CMakeLists.txt
      provides: Required API8 contract-test registration for the focused fingerprint control.
    - path: scripts/check-muhtari-api8.sh
      provides: Source route using shared full-input fingerprint and requiring the new control.
    - path: tests/installed-consumer/relocate-muhtari-api8.sh
      provides: Relocated-installed route using the same full-input fingerprint implementation.
  key_links:
    - from: scripts/check-muhtari-api8.sh
      to: scripts/source-worktree-fingerprint.sh
      via: API8 source evidence calls the shared fingerprint function.
    - from: tests/installed-consumer/relocate-muhtari-api8.sh
      to: scripts/source-worktree-fingerprint.sh
      via: API8 installed evidence calls the identical shared function.
    - from: tests/muhtari_api8_source_fingerprint_controls.sh
      to: scripts/source-worktree-fingerprint.sh
      via: Temporary Git repositories exercise the production fingerprint function.
    - from: CMakeLists.txt
      to: tests/muhtari_api8_source_fingerprint_controls.sh
      via: The focused control is a required member of the existing API8 contract inventory.
---

<objective>
Make API8 route source identity change whenever any tracked or untracked build input in the project input roots changes.

Purpose: Close review warning WR-01, where build-relevant changes to omitted files leave the reported source worktree fingerprint unchanged.
Output: One shared fingerprint helper, both existing API8 report generators wired to it, and a focused regression registered with the existing API8 contract tests.
</objective>

<context>
@AGENTS.md
@.planning/WORKFLOW.md
@.planning/skills/libfuturo-workflow/SKILL.md
@.planning/workstreams/core-profiles/STATE.md
@.planning/workstreams/core-profiles/phases/01-pal-public-consumer-proof/01-REVIEW.md
@scripts/check-muhtari-api8.sh
@tests/installed-consumer/relocate-muhtari-api8.sh
@CMakeLists.txt

Scope: Implement the source worktree fingerprint repair only. Preserve the existing API8 source and relocated-installed identity model and report fields; use the existing canonical API8 route and its CTest inventory, with no new route, CI job, public API, dependency, milestone requirement, or roadmap change. Do not rerun the API7 check for this fingerprint-only repair. Hash source bytes into the digest without writing file contents to logs or evidence.

Source audit:

| Source | Item | Coverage |
|--------|------|----------|
| GOAL | Harden API8 source worktree fingerprints for tracked and untracked build inputs | Shared helper and dual route wiring |
| REQ | CONS-01 exact source/build identity for source and installed consumers | Both reports use the same full-input digest |
| RESEARCH | Review WR-01 found fixed path lists omit tracked PAL dispatch source/header files; route generators also omit untracked build inputs | Enumerate tracked and untracked files in the specified input roots and hash contents without outputting them |
| CONTEXT | Keep one canonical API8 route, existing identity/report contracts and dependency surface; no new CI job or API7 rerun | Focused control is registered in the existing API8 contract test inventory |
</context>

<tasks>

<task type="tracer" tdd="true">
  <name>Task: Fingerprint every API8 build input and prove tracked and untracked changes</name>
  <files>scripts/source-worktree-fingerprint.sh, scripts/check-muhtari-api8.sh, tests/installed-consumer/relocate-muhtari-api8.sh, tests/muhtari_api8_source_fingerprint_controls.sh, CMakeLists.txt</files>
  <read_first>scripts/check-muhtari-api8.sh, tests/installed-consumer/relocate-muhtari-api8.sh, CMakeLists.txt, tests/muhtari_api8_result_controls.cmake</read_first>
  <behavior>
    - In a temporary Git repository, changing tracked CMakeLists.txt and a tracked file beneath each of cmake/, src/, include/, scripts/, and tests/ changes the computed digest.
    - In a temporary Git repository, adding an untracked top-level CMake module and an untracked file beneath each of cmake/, src/, include/, scripts/, and tests/ changes the computed digest.
    - Repeating the function against unchanged inputs yields the same digest, and files outside the declared input roots do not enter its input set.
    - Missing, unreadable, or otherwise unhashable in-scope inputs make the helper fail instead of emitting a clean-looking digest.
    - The source and relocated-installed route reports use the same helper and continue to emit only the existing commit, worktree fingerprint, and build fingerprint fields; the focused control emits no source sentinel bytes.
  </behavior>
  <action>First add a focused shell control that creates and commits a minimal temporary Git repository, sources the production helper, and exercises the full declared input set: change tracked CMakeLists.txt and a tracked file beneath each of cmake/, src/, include/, scripts/, and tests/; then separately add an untracked top-level CMake module and an untracked file beneath each of those five directories. Require a distinct digest for every mutation and stable output for unchanged inputs. Use a unique sentinel in test source content and assert it never appears in helper output. Implement the helper with only existing shell and Git/hash utilities, deterministic path/content framing, and a digest-only stdout contract; include tracked and untracked files relevant to CMakeLists.txt and the five declared directories. Include staged and unstaged tracked content as present on disk, detect tracked deletions or read failures as errors, and fail if Git enumeration or hashing is incomplete. Do not print source contents to stdout/stderr, reports, or test evidence. Replace the duplicate fixed path-list fingerprint blocks in both existing API8 report generators with calls to this helper, preserving their surrounding source_commit, source_worktree_fingerprint and build_fingerprint fields and all other identity checks. Register the control with the existing API8 contract label and required test manifests, including the static API8 test inventory in scripts/check-muhtari-api8.sh; add no CI workflow or separate route. Keep the change scoped to the named input roots and do not modify the report schema or API7 behavior.</action>
  <verify>
    <automated>tests/muhtari_api8_source_fingerprint_controls.sh</automated>
    <automated>cmake -S . -B build/muhtari-api8 -DLIBFUTURO_ENABLE_MUHTARI=ON -DLIBFUTURO_MUHTARI_API_REVISION=8 &amp;&amp; ctest --test-dir build/muhtari-api8 -R '^muhtari_api8_source_fingerprint_controls$' --output-on-failure --no-tests=error</automated>
    <automated>./scripts/check-muhtari-api8.sh</automated>
    <fails_when>A nonzero result from tests/muhtari_api8_source_fingerprint_controls.sh, its registered CTest invocation, or ./scripts/check-muhtari-api8.sh fails the task; rejected source/installed identity evidence also fails. Any tracked edit across CMakeLists.txt and all five directories, or any untracked addition across the top-level CMake input and all five directories, leaving the digest unchanged; a repeat clean digest being nondeterministic; a declared input being omitted or unreadable without failure; source bytes appearing in output; either report generator using a different implementation; or the focused test being absent from the API8 required inventory also fails the task.</fails_when>
  </verify>
  <done>Both API8 reports derive source_worktree_fingerprint from the same fail-closed digest over tracked and untracked build inputs in all declared roots, and the focused CTest control proves tracked and untracked changes alter that digest without exposing source bytes. Existing report identity fields remain unchanged; no new dependency, route, job, requirement, or roadmap edit is introduced.</done>
</task>

</tasks>

<threat_model>
## Trust Boundaries

| Boundary | Description |
|----------|-------------|
| Build source tree → API8 route evidence | Dirty or untracked project inputs could affect compiled outputs while escaping the recorded source identity. |

## STRIDE Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation Plan |
|-----------|----------|-----------|----------|-------------|-----------------|
| T-261111-LKT-01 | Tampering | API8 source worktree fingerprint | high | mitigate | Deterministically hash tracked and untracked files in every declared build-input root; fail closed on enumeration or content-read errors; prove both mutation types alter the digest. |
| T-261111-LKT-02 | Repudiation | API8 route evidence generation | medium | mitigate | Use the exact same helper for source and installed route evidence and retain existing source commit/build identities and report validation. |
| T-261111-LKT-SC | Tampering | Package installation | high | mitigate | Add no package-manager dependency or install; keep the existing declared dependency and package identity gates unchanged. |
</threat_model>

<verification>
Run the focused control directly and through its registered API8 CTest entry after configuring the existing API8 build directory. Inspect both report-generation call sites and the focused test's output-suppression assertion. Do not run the API7 check for this fingerprint-only repair; do not add a CI job or claim a fresh full-route qualification from the focused control.
</verification>

<success_criteria>
Tracked and untracked source changes within the declared build-input roots always alter the reported API8 source worktree fingerprint, both route reports share the same implementation, and only digests—not source bytes—are emitted. Existing API8 source/install identity checks remain in place.
</success_criteria>

<output>
Create `.planning/workstreams/core-profiles/quick/261111-lkt-harden-api8-source-worktree-fingerprints/261111-lkt-SUMMARY.md` with delivered changes, focused verification results, review outcome, and limits. Preserve milestone roadmaps, requirements, and the current phase position.
</output>
