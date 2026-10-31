# Start libfuturo

Prepared: 2026-10-31. **Upstream project context, ready for GSD questioning and scoping.** There is no implementation, accepted ABI, measured target support or initialized GSD state in this starter pack.

## What to build

**libfuturo is an independent open-source interface between console emulator cores and hosts.** It should make correct integration clear, portable, efficient and testable, and enable excellent native and browser play as well as independent developer tools. The recommended shape is a specification with a small SDK, executable conformance and focused reference integrations. Confirm those deliverable boundaries during initialization.

The point is to own coherent semantics and improve the whole integration experience. The project need not prove that libretro cannot express a particular feature to justify its existence. It is not a fork or an affiliated libretro release. A successor aspiration is welcome; compatibility, adoption and superiority require their own evidence.

Core authors, host integrators and tool builders are the direct users. Players benefit through reliable controls, presentation, progress, portability and recovery. Playstead is an intended consumer, not a required service or a limit on independent adoption.

The initial delivery should exercise a real core through a real consumer with lawful generated fixtures and hostile-boundary tests, then challenge the design with contrasting machine/host needs before freezing broad promises. Neither a paper-only API nor a full player GUI is the recommended first proof. A small first slice must preserve the ambitious destination.

## Read before initialization questions

Read [AGENTS.md](AGENTS.md), then these files in order. They are deliberately separated by question so later phase work can load only what it needs.

1. [Brief and governing intent](docs/bootstrap/brief.md): purpose, users, accepted direction, scope and proposed success outcomes.
2. [Ecosystem and ownership](docs/bootstrap/ecosystem.md): core/host/player/tool boundaries and ASCII map.
3. [Architecture guidance](docs/bootstrap/architecture.md): candidate semantic contract and hard integration pitfalls.
4. [Open decisions](docs/bootstrap/decisions.md): recommended starting positions, alternatives and evidence needed to decide.
5. [Engineering principles](docs/bootstrap/engineering.md): transferable software and maintenance practices, including failure modes to avoid.
6. [Verification strategy](docs/bootstrap/verification.md): how to automate proof at core, adapter, installed consumer and actual host boundaries.
7. [GSD operating guidance](docs/bootstrap/workflow.md): lifecycle, rolling roadmap upkeep, automation, handoffs and model preferences.
8. [Roadmap candidates](docs/bootstrap/roadmap.md): immediate/near/mid/long outcomes, dependencies and reprioritization triggers.
9. [Public references](docs/bootstrap/references.md): primary documentation and the exact limits of this preparatory research.

Use the [glossary](docs/bootstrap/glossary.md) when distinguishing API/ABI, guest time, saves/states, determinism or qualification. These distinctions should survive into project requirements and contributor documentation.

The name, open-source direction and quality principles are maintainer direction. Tables marked recommendation or candidate require selection; they are not already validated requirements. No performance, browser, device or migration result has been demonstrated here.

## Run in a fresh Codex session

Open this project directory as the workspace and enter this agent command:

```text
$gsd-new-project @START-HERE.md
```

This is a Codex skill command, not a shell command. Use the installed `gsd-new-project` workflow and its current validation, configuration, question and approval behavior. The attached document supplies upstream context; it is not a request to bypass those steps. This starter pack does not invoke the workflow itself.

Prefer an interactive start: language/API/ABI/loading, the first core/host proof, mandatory capabilities, initial support matrix and measurable acceptance still need concrete decisions. `--auto` would accept too many currently unsettled choices and may continue into downstream work. Do not initialize with `$gsd-new-milestone`; that command is for an existing project after initialization.

Use the supplied brief as the opening description. Avoid making the maintainer repeat settled goals. Ask focused questions that resolve material choices and distinguish the North Star from the first milestone. Research only the concrete remaining uncertainty, checking current primary sources before adopting a version-specific toolchain or platform policy.

## Expected result of the next workflow

Let GSD create its own `.planning/PROJECT.md`, config, research if useful, requirements, active roadmap and state. Do not mistake these bootstrap notes for those files or infer that documentation-only inputs are an existing implementation. Define the active milestone with observable acceptance and record unresolved hypotheses explicitly.

Carry the engineering and automation principles into project instructions, and establish the rolling product-roadmap upkeep described in [workflow](docs/bootstrap/workflow.md). Preserve the distinction between accepted scope, roadmap candidates and qualified results. A later workflow may supersede a recommendation; record why in this project and reconcile affected current guidance.

No repository publication, release, external account action, hardware execution or changes to another project are authorized merely by reading this pack. Those actions follow the user's instruction and the selected workflow's actual authority.
