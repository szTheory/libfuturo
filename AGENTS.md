# libfuturo: maintainer and agent guidance

## Start and authority

Read [START-HERE.md](START-HERE.md). During project initialization, read every document in its bootstrap reading list before asking questions or proposing scope. This is a greenfield project with upstream context, not an implemented SDK.

Explicit current user decisions govern. After initialization, `.planning/PROJECT.md`, `REQUIREMENTS.md`, the active `ROADMAP.md` and `STATE.md` own accepted scope and current execution. Bootstrap recommendations explain intent and alternatives; they are not a frozen API or an implementation claim. Preserve these authored instructions when GSD refreshes generated project summaries.

## Working agreement

- Speak as an engineering colleague: direct language, conventional domain names, concrete consequences. Explain necessary unfamiliar terms. Provide an ASCII alternative for architecture diagrams.
- Read available context before asking. Ask when an answer changes scope, authority, risk, cost, irreversible action or an actual workflow boundary. Recommend a concrete option and explain its tradeoff. Follow the invoked GSD workflow's required questions; avoid additional acknowledgment gates.
- For this initialization, front-load upstream decision research before further scope questioning: use authorized GPT-6 Luna agents at extra-high reasoning effort to explore distinct decisions, synthesize a coherent recommendation, and challenge consequential assumptions until further research adds little. Research informs GSD; it does not accept milestone scope or replace its gates. Present recommendations before a focused interview grounded in the research documents.
- Continue authorized work through implementation, appropriate tests and review. Preserve unresolved stops; a prior approval does not create authority for another milestone, hardware run, public release or renewed budget.
- Finish with the actual outcome, concrete remaining blocker and who acts next. Keep detailed logs and internal workflow metadata in linked project artifacts. Give progress updates when new information arrives.
- For authorized lightweight delegation in Codex, prefer GPT-6 Luna (`gpt-6-luna`) at extra-high (`xhigh`) reasoning effort. Use stronger synthesis/review when the tradeoff warrants it. Follow installed GSD model-resolution rules; do not invent config keys or treat a model preference as permission to spawn.

## Product and architecture

- libfuturo is the selected project name: an independent open-source console emulator core/host interface. Keep successor aspirations separate from affiliation, compatibility or measured superiority claims.
- Aim high in capability and quality. Existing core/host implementations can evolve; one small proof is a delivery sequence, not a permanent ceiling. Native and browser play both matter.
- Keep one canonical machine implementation per core with thin adapters where useful. An optional libretro bridge must not weaken the native contract or claim capabilities its source core lacks.
- For the initial headless proof, evaluate maintainer-owned nesturbator and muhtari as preferred real-core candidates. A small synthetic conformance core may enable CI and development before integration is ready, but final acceptance still requires an actual real core through the public consumer boundary. Preserve the other repositories' workflows, clean-room rules and safety stops; integration research does not authorize edits or operational runs there.
- The accepted initial deployment uses selected trusted core libraries linked into the host process. Independently installable native plugins and crash isolation are deferred; an in-process core failure can affect its host. Do not silently broaden that trust model or treat error handling as containment.
- Specify ownership, guest time, lifetimes, errors, limits and side effects. Separate persistent game saves, machine snapshots and host-managed durable revisions. See [architecture](docs/bootstrap/architecture.md).
- Keep core semantics independent of device APIs, UI frameworks, account services and application configuration files. An in-process native API is not a sandbox; Wasm/WASI compilation is not browser qualification.
- Prefer a small flat dependency surface and explicit domain boundaries. Copy small understandable helpers only with provenance, license and maintenance ownership; justify complex dependencies by concrete benefit and lifetime cost.

## Quality and workflow

- Use the installed GSD workflows for project initialization, milestones and phase work. During initialization establish `.planning/PRODUCT-ROADMAP.md` as the rolling immediate/near/mid/long view; active milestone commitments belong in `.planning/ROADMAP.md`. Refresh both at milestone selection and close, relevant phase transitions and meaningful new evidence. Never mark unrun work complete. See [workflow](docs/bootstrap/workflow.md).
- Automate repeatable checks and use the same canonical commands locally and in CI. Verify behavior at the shipped consumer boundary, happy/error/boundary cases and critical negative controls. See [verification](docs/bootstrap/verification.md).
- Run current checks after the final change before claiming completion or committing. Report their precise scope. Keep unrun, unsupported and failed checks distinct. Measure before optimizing; avoid evidence machinery that displaces product work.
- Keep documentation, interface declarations, examples, tests and compatibility policy aligned. Test installed artifacts separately from source tests. Gate releases on the exact validated source/artifact identities.
- Public builds/tests must work from this checkout and declared public dependencies. Do not search unrelated local repositories automatically or modify another project without authorization.
- Keep PII, credentials, raw saves, commercial ROM/BIOS bytes, protected SDKs and confidential records out of tracked files, logs and fixtures. Use generated/licensed test content. Apache-2.0 is the planned default for new original code; verify rights and required notices before applying licensing or copying third-party material.
