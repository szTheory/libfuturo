# Requirements: libfuturo

**Defined:** 2026-10-31  
**Status:** v1 requirements and phase mappings are approved; 17 of 25 v1 requirements are verified, and 8 remain pending. CORE-03 remains pending for broad parser-input coverage.
**Core Value:** A core and host can integrate correctly from explicit, testable rules, with predictable ownership, timing and failure behavior.

## v1 Requirements

These requirements define the initial experimental native headless milestone. “Host” and “core author” are the direct users; player-visible gameplay and broader compatibility remain separate qualification work. Native callers must satisfy documented memory/handle/lifetime preconditions. An error contract is not protection against arbitrary invalid pointers or a malicious native module.

### Contract and SDK

- [x] **SPEC-01**: Core and host authors can implement the baseline from normative rules defining valid lifecycle states, ownership/lifetimes, time/input semantics, limits, errors and the owning layer's postconditions.
- [x] **SPEC-02**: An adopter can identify which contract surfaces are experimental and distinguish source API, binary ABI, core behavior, persistent-media and snapshot compatibility claims.
- [x] **SDK-01**: A host author can compile a C consumer against the public SDK without implementation-private headers, language-specific objects or UI/device-library types crossing its interface.

### Core Execution and I/O

- [x] **CORE-01**: A host can query core/build identity, supported baseline capabilities and applicable numeric limits, with unsupported capabilities reported explicitly.
- [x] **CORE-02**: A host can create, use and destroy an owned instance under documented serialized-call rules, including cleanup after partial initialization failure.
- [ ] **CORE-03**: A host can load bounded content and effective machine configuration, with refused load/validation/allocation failure preserving the prior usable session as specified.
- [x] **CORE-04**: A host can supply logical controller input and determine its declared sampling/ordering semantics for the selected profile.
- [x] **CORE-05**: A host can request bounded guest work and receive the declared time unit, actual progress, stop reason and any permitted atomic-quantum overshoot.
- [x] **CORE-06**: A host can consume software video with sufficient format, dimensions, stride/extent and ownership/lifetime information to interpret the produced output correctly.
- [x] **CORE-07**: A host can consume bounded audio output with explicit encoding, rate, channels/layout, produced count and ownership/lifetime.
- [x] **CORE-08**: A host can distinguish invalid, unsupported, over-limit and resource-exhaustion results and determine their documented state effects without treating partial guest progress as full success.

### Persistent Game Saves

- [x] **SAVE-01**: A host can obtain stable copies of game-written persistent media with the identity, geometry and change information needed to store the correct bytes for the loaded session.
- [x] **SAVE-02**: A host can import compatible persistent bytes before the selected profile begins execution, rejecting wrong identity or size before changing the live save contents.
- [x] **SAVE-03**: A fresh host process can restore the first process's committed game-save bytes and observe expected continued progress through the real core and generated fixture.
- [x] **SAVE-04**: A host write failure preserves the previous committed save, and a successful save acknowledgment corresponds to the exact payload/generation written.

### Synthetic Core and Conformance

- [x] **CONF-01**: An integrator can run a small synthetic core through the same public host boundary to obtain prescribed input, execution, A/V and persistent-media results.
- [x] **CONF-02**: An integrator can exercise deterministic invalid/unsupported requests, buffer boundaries, bounded-output pressure and controlled resource failures without relying on a real game to trigger them.
- [x] **CONF-03**: A maintainer can demonstrate that conformance checks detect deliberate implementation violations and report the relevant obligation and failure instead of passing vacuously.

### Real-Core Proof

- [x] **REAL-01**: An integrator can run an exact publicly reproducible nesturbator pin through a thin adapter using its existing public C library and the libfuturo host/consumer path; synthetic-only success cannot satisfy this gate.
- [x] **REAL-02**: An integrator can reproduce the real-core input/A/V/save proof using owned generated cartridge fixtures with recorded source, generation inputs, identity and applicable rights/notices.

Nesturbator is the preferred selected candidate. If its public pin, API or fixture proves unsuitable, a core substitution must preserve these observable outcomes and be recorded as an explicit requirement/roadmap revision. No criterion depends on private sibling-checkout paths, unreleased local changes, or restarting stopped upstream CI/campaigns.

### Installed Consumer and Adoption

- [x] **CONS-01**: A separate consumer can build and run against a staged and relocated SDK/core installation using only installed public files and declared dependencies.
- [x] **CONS-02**: A new integrator can reproduce the supported consumer proof from documented public inputs and determine the exact core/host/build/target profile and artifact identity exercised.

### Automated Verification

- [x] **AUTO-01**: A contributor can run one canonical required verification route locally and in CI for the selected native profile, including the real adapter, installed-consumer and save-restart seams.
- [x] **AUTO-02**: The maintainer receives executable verification references and truthful outcomes for the initial acceptance behaviors, with agent-verifiable checks performed by the agent rather than assigned as user-run UAT.
- [x] **AUTO-03**: Required-check aggregation rejects a deliberately failed, unexpectedly skipped/cancelled or missing required proof while retaining explicitly advisory/unsupported outcomes as distinct statuses.

## v2 Requirements

Candidate future scope, not initial completion obligations. Each requires an explicit later outcome and qualification:

- **CORE-09**: An integrator can use muhtari as a contrasting real core through the same host/conformance route, with its actual device/save/rate capabilities represented honestly.
- **PLAY-01**: A user can complete a focused native play session with physical input, displayed video, audio pacing, pause/focus handling and recovery on a named host profile.
- **BROW-01**: A user can run a real core through an actual browser binding with supported input, A/V, bounded turns, storage failures and page lifecycle/recovery tested on a named deployment.
- **SNAP-01**: A host can capture and restore compatible machine snapshots, with rejected restore preserving the active machine and committed progress.
- **REPLAY-01**: A tool can reproduce a declared input/external-event timeline and identify first divergence under pinned determinism conditions.
- **PLUG-01**: A host can install/update separately built cores through a deliberately versioned binary loading contract.
- **ISOL-01**: A host can contain specified faulty/untrusted-core behavior through a qualified runtime/process boundary on a named target.
- **BRIDGE-01**: An integrator can use an explicitly selected libretro compatibility route with truthful source-core limitations that do not weaken the native contract.
- **TOOL-01**: A tool can consume optional bounded machine observations with units, consistency point and loss/unsupported reporting, separate from game interpretations or AI hypotheses.
- **GPU-01**: A host can negotiate a selected accelerated output profile with explicit resource ownership, synchronization and device-loss behavior.

## Out of Scope

| Feature or claim | Reason |
|------------------|--------|
| Synthetic-only completion | The accepted milestone requires an actual real-core consumer and save-restart proof |
| Stable universal plugin ABI or portable cross-core/build snapshots in v1 | Needs independent deployment, contrasting implementations and compatibility evidence |
| Full player/library UI, accounts, cloud synchronization or storefront | Separate consuming-product responsibilities |
| PC-game/Proton compatibility runtime | Outside the console core/host domain |
| Universal sub-frame timing, concurrency, GPU fallback or all-platform support | A first frame-oriented software profile cannot establish these capabilities |
| Hardware accuracy or Steam Deck qualification inferred from conformance | Each needs its own scoped oracle/device evidence; existing gameplay reports cover another host route |
| Private saves, commercial ROM/BIOS bytes or secret-dependent test inputs | Public checks must be lawful and reproducible from declared inputs |
| Automatic publication, other-project changes or renewed CI/hardware runs | Requires its own authority and must preserve existing stops |

## Definition of Done

All confirmed v1 requirements are implemented and verified for the selected profile. The real core, generated fixture, public adapter, installed consumer and fresh-process save journey pass with calibrated failure controls. Required missing/failed/unsupported evidence remains visible. Interface/docs/examples and exact source/artifact identities agree. The synthetic core remains useful fault coverage, not the real-core oracle or a substitute for real integration.

Workflow behavior follows [WORKFLOW.md](WORKFLOW.md): automate repeatable engineering verification, use CI for recurring value, review evidence-backed iteration bottlenecks without weakening gates, and reserve user input for material decisions or genuinely user-dependent checks. Required GSD confirmation/phase boundaries remain distinct from user-run testing.

## Traceability

Requirements and phase mappings are confirmed. Each approved v1 requirement has one primary acceptance phase in the approved [roadmap](ROADMAP.md). The maintainer selected vertical slices. Mappings do not claim implementation or verification, and work may begin before its primary acceptance phase.

| Requirement | Phase | Status |
|-------------|-------|--------|
| SPEC-01 | Phase 4 | Complete |
| SPEC-02 | Phase 1 | Complete |
| SDK-01 | Phase 1 | Complete |
| CORE-01 | Phase 1 | Complete |
| CORE-02 | Phase 1 | Complete |
| CORE-03 | Phase 2 | Pending |
| CORE-04 | Phase 1 | Complete |
| CORE-05 | Phase 1 | Complete |
| CORE-06 | Phase 1 | Complete |
| CORE-07 | Phase 1 | Complete |
| CORE-08 | Phase 2 | Complete |
| SAVE-01 | Phase 3 | Complete |
| SAVE-02 | Phase 3 | Complete |
| SAVE-03 | Phase 3 | Complete |
| SAVE-04 | Phase 3 | Complete |
| CONF-01 | Phase 1 | Complete |
| CONF-02 | Phase 2 | Complete |
| CONF-03 | Phase 4 | Complete |
| REAL-01 | Phase 2 | Complete |
| REAL-02 | Phase 3 | Complete |
| CONS-01 | Phase 4 | Complete |
| CONS-02 | Phase 4 | Complete |
| AUTO-01 | Phase 4 | Complete |
| AUTO-02 | Phase 4 | Complete |
| AUTO-03 | Phase 4 | Complete |

**Coverage:**

- v1 requirements: 25 approved
- Mapped to phases: 25 — exactly one primary phase each; roadmap approved
- Unmapped: 0

---
*Requirements drafted: 2026-10-31 from accepted project direction and completed research.*
*Last updated: 2026-11-01 after Phase 3 verification; CORE-03 remains pending for broad parser-input coverage.*
