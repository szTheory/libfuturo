---
phase: quick-261110-ipp
plan: "01"
type: execute
wave: 1
depends_on: []
files_modified:
  - docs/nesturbator-profile.md
  - docs/muhtari-snapshot-fixture.md
autonomous: true
requirements: [DOC-01]
estimate:
  tokens: 1750
  raw_tokens: 3500
  tasks: 2
  confidence: med
must_haves:
  truths:
    - Readers can follow the Nesturbator load-case reference to source shipped in the public candidate.
    - Neither edited product document links to a missing or maintainer-only planning artifact.
    - Existing qualification scope, counts, limitations and historical evidence remain unchanged.
  artifacts:
    - path: docs/nesturbator-profile.md
      provides: Public link to the executable load-case definitions
    - path: docs/muhtari-snapshot-fixture.md
      provides: Fixture scope without an unavailable local-report hyperlink
  key_links:
    - from: docs/nesturbator-profile.md
      to: tests/nesturbator_load_cases.h
      via: Relative Markdown link to the 66 admission, 62 layout and 179 board/RAM cases
---

<objective>
Repair two stale product-document links before creating a public source candidate that omits local GSD records.

Purpose: Keep published documentation navigable without exposing maintainer-only paths or changing qualification claims.
Output: Two small documentation edits and a recorded one-off link check; no new test suite, dependency, build, CI run or publication.
</objective>

<execution_context>
@$HOME/.codex/gsd-core/workflows/execute-plan.md
@$HOME/.codex/gsd-core/templates/summary.md
</execution_context>

<context>
@AGENTS.md
@.planning/WORKFLOW.md
@.planning/workstreams/browser-host/STATE.md
@docs/nesturbator-profile.md
@docs/muhtari-snapshot-fixture.md
@tests/nesturbator_load_cases.h
</context>

## Source audit

| Source | Item | Coverage |
|---|---|---|
| GOAL | Parent's scoped Quick request: remove two stale local-artifact links from public product docs | Tasks 1–2 |
| REQ | DOC-01: instructions describe their route and limits accurately | Tasks 1–2 preserve claims and limitations |
| RESEARCH | Internal source inspection: the load-case header declares 66 + 62 + 179 = 307 cases; both old targets are missing | Task 1 uses the actual header; Task 2 removes the unavailable report link |
| CONTEXT | Parent direction: preserve local GSD evidence and unrelated untracked files; no product code changes | Task actions and completion checks |

Discovery level 0: existing documentation and source only; no external facts or dependencies are introduced. The scoped link check was run before planning and reported both old targets as missing and maintainer-only.

<tasks>
<task type="tracer">
  <name>Task 1: Connect the Nesturbator profile to shipped case definitions</name>
  <files>docs/nesturbator-profile.md</files>
  <action>Replace the old load-matrix hyperlink in the paragraph describing 307 literal cases with a relative link to tests/nesturbator_load_cases.h, using a label such as “the load-case definitions.” The target declares the admission, layout and board/RAM case arrays and counts used by tests/nesturbator_load_corpus.c. Keep the count, category descriptions, canonical marker and scope limitations unchanged. Edit only the hyperlink wording and target; do not alter source tests, historical evidence or sibling repositories.</action>
  <verify>
    <automated>node --input-type=module -e 'import assert from "node:assert/strict"; import {readFileSync} from "node:fs"; const doc=readFileSync("docs/nesturbator-profile.md","utf8"); assert.match(doc,/\]\(\.\.\/tests\/nesturbator_load_cases\.h\)/); const source=readFileSync("tests/nesturbator_load_cases.h","utf8"); const counts=["ADMISSION","LAYOUT","BOARD_RAM"].map(name=>Number(source.match(new RegExp("#define LF_LOAD_"+name+"_CASE_COUNT ([0-9]+)U"))[1])); assert.equal(counts.reduce((a,b)=>a+b,0),307);' && git diff --check d2d6058 -- docs/nesturbator-profile.md docs/muhtari-snapshot-fixture.md</automated>
  </verify>
  <done>The profile links to the existing public header, whose declared counts total 307, and its qualification prose is otherwise unchanged.</done>
</task>

<task type="auto">
  <name>Task 2: Remove the unavailable Muhtari report pointer and check both documents</name>
  <files>docs/muhtari-snapshot-fixture.md</files>
  <action>Delete the final sentence that directs readers to the archived local macOS report. The preceding paragraph already states the source/moved-install route and all limits; retain it verbatim. Preserve the local evidence record without copying it into product documentation, adding a replacement private path, or inventing public qualification evidence. Check every relative Markdown file link in both edited documents with the one-off command below, then review the diff to confirm only the two intended reference edits landed. Add no permanent test or build rerun for this reversible documentation-only change.</action>
  <verify>
    <automated>node --input-type=module -e 'import assert from "node:assert/strict"; import {existsSync,readFileSync} from "node:fs"; import path from "node:path"; for(const file of ["docs/nesturbator-profile.md","docs/muhtari-snapshot-fixture.md"]){for(const match of readFileSync(file,"utf8").matchAll(/\[[^\]]+\]\(([^)]+)\)/g)){const target=match[1].split("#")[0]; if(!target || /^[a-z][a-z0-9+.-]*:/i.test(target)) continue; assert.equal(target.split(/[\\/]/).includes(".planning"),false,`${file}: maintainer-only link`); assert.ok(existsSync(path.resolve(path.dirname(file),target)),`${file}: missing ${target}`);}}' && git diff --check d2d6058 -- docs/nesturbator-profile.md docs/muhtari-snapshot-fixture.md</automated>
  </verify>
  <done>All relative file links in both documents resolve without local planning targets; the Muhtari route limits and all evidence records remain intact.</done>
</task>
</tasks>

<threat_model>
## Trust boundaries

| Boundary | Description |
|---|---|
| Maintainer records to public documentation | Public instructions must not depend on local paths or imply unavailable evidence is a public proof. |

## STRIDE register

| Threat ID | Category | Component | Severity | Disposition | Mitigation |
|---|---|---|---|---|---|
| T-261110-ipp-01 | Information Disclosure | Product-document links | medium | mitigate | Link Nesturbator to shipped source and remove the unavailable Muhtari report pointer; check both documents' relative file targets. |
| T-261110-ipp-02 | Repudiation | Qualification prose | medium | mitigate | Limit edits to references and preserve all existing qualification scope, counts and exclusions. |
| T-261110-ipp-SC | Tampering | Package installation | high | mitigate | No package-manager install or new dependency is permitted. |
</threat_model>

<verification>
Run both task commands after their relevant edit. The whitespace checks compare the source baseline d2d6058 with the current two-document working tree, so they cover edits before and after task commits. Inspect the two-file patch and confirm no source/test/evidence file changed. Keep the current phase and external gates unchanged; no human UAT is required.
</verification>

<success_criteria>
The two product documents contain working public references, all prior scope limitations remain, local GSD evidence and unrelated files are preserved, and the Quick summary records the one-off checks honestly.
</success_criteria>

<output>
Create .planning/workstreams/browser-host/quick/261110-ipp/SUMMARY.md with the exact edits and commands/results; do not mark Plan 03-05 or the milestone complete.
</output>
