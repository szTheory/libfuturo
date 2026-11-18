# ADR: Runtime and State-Identity Boundary for Playstead

**Status:** Recommended; independently reviewed in [12-REVIEW.md](12-REVIEW.md)
**Date:** 2026-11-17
**Scope:** LibFuturo architecture decision only. This record does not authorize or describe a Playstead implementation.

## Decision

Preserve existing mGBA sessions, battery-save records, and machine snapshots under their existing mGBA runtime identity. If a later, separately authorized implementation is selected, recommend offering LibFuturo as an explicit runtime choice for selected new sessions. A new LibFuturo session must receive its own runtime identity and runtime-owned save and snapshot namespaces. It must never silently redirect an existing session or share a durable revision with mGBA.

This is a conditional architecture recommendation for LibFuturo planning, not a Playstead adoption, product, or implementation decision. The v1.4 work does not establish that Playstead has the necessary integration seam, that a user outcome requires a second runtime, or that its current record model can represent the proposed identities. Keep mGBA as the only runtime if the authorized source review finds no concrete user outcome for the qualified LibFuturo route, if the exact consumer boundary cannot preserve existing records, or if the required installed-consumer evidence cannot be produced. Reconsider a worker only if evidence identifies a process-level containment need. Reconsider migration only under a separately authorized migration proposal with the evidence in this record.

## Options and tradeoffs

The runtime choice is separate from the process boundary. A second runtime does not require a worker process, and a process wrapper alone does not create a proven sandbox.

| Runtime option | User impact | Maintenance cost | Compatibility risk | Evidence that could change or settle the choice |
|---|---|---|---|---|
| **1. Keep mGBA as the only runtime** | Existing sessions and records keep their present route. Users do not receive the proposed LibFuturo route for new sessions. | Lowest ongoing cost: no second runtime integration or duplicate support route. | Lowest incremental risk to existing records. It does not answer a demonstrated need that only the qualified LibFuturo profile can meet. | Retain this option if no concrete user outcome justifies a second route, or if authorized source review and a bounded consumer trial cannot preserve the existing record path. A specific unmet user need and passing exact-profile consumer proof would support reconsidering option 2. |
| **2. Add LibFuturo for explicitly selected new sessions; retain mGBA records** | Users choose the runtime when creating a new supported session. Existing sessions continue to select their mGBA records; the new route can be abandoned without reinterpreting them. | Highest ongoing cost of the additive choices: two runtime paths, separate selection/support behavior, and independently tested save and snapshot namespaces. | Contained by explicit selection, distinct identities, mismatch refusal, and single-writer ownership. It remains possible to choose the wrong route or expose an unsupported profile; exact Playstead entry points and package identities are unknown. | This is the recommended direction only if authorized source review confirms a viable boundary, a named user outcome supports it, and a relocated installed consumer passes the new-session/reopen journey plus wrong-runtime/content controls without changing mGBA records. |
| **3. Replace mGBA or migrate existing sessions and records** | Could eventually reduce the number of runtime choices, but may hide or strand saves/checkpoints if behavior differs or conversion is incomplete. | Highest near-term cost: exact source/target identity, converter, verification, rollback, failure reporting, and ongoing compatibility policy. A successful cutover might reduce dual-runtime upkeep later, but that is unmeasured. | Highest risk. A machine snapshot belongs to its core's serialization model; battery-save byte extent or a console label does not prove semantic compatibility. No mGBA-to-LibFuturo converter or interoperability is established. | Reconsider only after a named user requirement makes migration necessary and an authorized, independently reviewed converter proves exact identities, non-mutating refusal, preserved source, reopen-and-verify, and rollback for generated or licensed fixtures. Otherwise retain option 1 or 2. |

| Process option | User and failure effect | Maintenance cost | Isolation/compatibility risk | Evidence that could change the choice |
|---|---|---|---|---|
| **Trusted in-process core** | Smallest path consistent with LibFuturo's accepted deployment. A native core fault may crash or corrupt the host process. | Lower than a worker: no IPC protocol, child lifecycle, restart policy, or cross-process persistence coordination. | Provides no sandbox or crash isolation. Trust in selected native code remains an explicit assumption. | Use only if the authorized adopter review finds the trusted-core model acceptable. A documented containment requirement or observed failure impact would trigger a separate worker decision. |
| **Supervised worker process** | Can separate process failure effects only to the extent that operating-system policy and IPC enforce the intended boundary. It may add startup, shutdown, and failure states visible to users. | Higher: versioned IPC, bounded message handling, OS policy, package trust, lifecycle, resource limits, diagnostics, restart/failure handling, and host-owned persistence coordination. | A process boundary without restrictive OS policy is not a sandbox. Serialization, host crashes, timeouts, and worker failure create new consistency and recovery risks. | Select only after a concrete process-level need is recorded and an implementation plan specifies OS policy, versioned IPC, lifecycle and resource limits, failure semantics, persistence ownership, and injected crash/denial evidence. |

## Evidence and confidence

The [v1.4 runtime-boundary research summary](../../research/v1.4-runtime-boundary/SUMMARY.md) synthesizes the investigated options and evidence limits. The table distinguishes project evidence from general implementation examples and from Playstead facts that remain unknown. The v1.3 result is a precise LibFuturo SDK qualification, not evidence that Playstead uses the SDK or that its records interoperate with mGBA.

| Claim | Evidence | Claim type | Limit |
|---|---|---|---|
| LibFuturo's selected deployment links trusted native cores into the host process; it does not provide crash isolation or a sandbox. | [Project architecture](../../../../../docs/bootstrap/architecture.md) and [v1.3 milestone audit](../../milestones/v1.3-MILESTONE-AUDIT.md). | Documented fact about LibFuturo's accepted model. | Does not establish Playstead's current process model or authorize changing it. A native API, opaque state, or filesystem-denial test does not create containment. |
| The v1.3 installed route exercised one generated `gabbaboy-dmg-v1` / `gabbaboy-dmg-default` DMG MBC1 tuple on Darwin/arm64, with GabbaBoy v0.3.0 and the recorded LibFuturo/GabbaBoy build identities. | [Phase 11 installed qualification](../../milestones/v1.3-phases/11-relocated-installed-snapshot-qualification/11-QUALIFICATION.md) and [v1.3 audit](../../milestones/v1.3-MILESTONE-AUDIT.md). The qualification binds LibFuturo source commit `48006ffc7f894d433a8b6ef4d735463456deaaf7`, fingerprint `sha256:cd824cd3f5726965e5fe27633ace3bbfa9b3296749020b2da078370bbeba30fa`, build ID `sha256:9c23eb73b73c17e196f1f37a7c244bf48bea4ffdc2ea5449aec863dce8299598`, GabbaBoy v0.3.0 source `a3f3390451f9a893aa47475f15a722ada86daaa6`, a generated 32 KiB ROM, API/DMG behavior revisions 1/4, native-state format/behavior 1/1, snapshot-adapter API/behavior 1/5, and local Darwin/arm64. | Documented fact about the named LibFuturo route. | One generated profile and target only. It does not qualify Playstead, any mGBA build, cross-runtime save/state use, other profiles/platforms, portable snapshots, crash durability, or broad game compatibility. |
| The reviewed mGBA Game Boy serializer source contains a version magic, ROM CRC, model and CPU, memory, timing, video, and audio fields; the public core header exposes separate state-size/save/load operations and savedata clone/restore operations. | [mGBA Game Boy serializer](https://github.com/mgba-emu/mgba/blob/master/src/gb/serialize.c), [serialized-state definition](https://github.com/mgba-emu/mgba/blob/master/include/mgba/internal/gb/serialize.h), and [mGBA core API](https://github.com/mgba-emu/mgba/blob/master/include/mgba/core/core.h). | Documented fact about the cited mGBA source revision. | The links track `master`, not a Playstead-pinned build. They illustrate implementation-specific state and distinct API seams; they do not identify Playstead's mGBA build, prove compatibility behavior for it, or establish an mGBA-to-LibFuturo conversion. |
| Libretro documents serialization as optional core-provided internal state with a size contract. | [Libretro core serialization guidance](https://docs.libretro.com/development/cores/developing-cores/#retro_serialize_size-retro_serialize-and-retro_unserialize). | Documented fact about the Libretro contract. | This is general core-host guidance, not evidence about Playstead, its mGBA version, or a shared state format. |
| A second-runtime route can be made reversible for existing users if new sessions are explicitly selected and have distinct runtime-owned records. | Inference from the accepted identity and persistence rules in [project architecture](../../../../../docs/bootstrap/architecture.md), plus the exact route limits above. | Inference. | Requires implementation evidence that selection is explicit and refusals do not alter records; it is not a claim about current Playstead behavior. |
| Playstead's current version, process topology, exact mGBA core/build, state format/identity, save and snapshot schema, session entry points, and any need for a worker or migration. | No current Playstead source/data-model inspection is authorized in v1.4. The workstream [requirements](../../REQUIREMENTS.md) and [Phase 12 context](12-CONTEXT.md) preserve these as unknown until a separately authorized review. | Unknown. | Do not infer these details from LibFuturo qualification, old planning context, a console label, a byte count, or a source link to mGBA `master`. |

The recommendation has high confidence as a record-preservation rule and as a boundary around the exact LibFuturo evidence. Confidence in Playstead-specific implementation cost, user impact, feasibility, and process needs is limited until the authorized read-only review and named user outcome exist.

## Runtime and persistence identity

Every LibFuturo session record must be bound to the full identity needed to decide whether that record belongs to the selected runtime:

| Identity component | Required identity |
|---|---|
| Runtime/core/build | Runtime implementation (`libfuturo`), core identifier, exact core source/release and build identity, LibFuturo build/package identity, and the relevant target/build configuration. |
| Profile/effective configuration | Profile identifier and revision plus the effective machine configuration that changes behavior. Preserve requested and effective values where they differ. |
| Content | Exact content identity, such as a cryptographic digest and any relevant patch or constituent-media identity. A display title or console/system label is not an identity. |
| Snapshot format | Snapshot envelope version and the core-native state and adapter-continuation format revisions required by the selected route. This is an exact compatibility key, not a promise of cross-build portability. |

Keep battery-save media and whole-machine snapshots as separate, runtime-owned namespaces. A host-managed durable revision also remains distinct from an in-memory dirty state or captured snapshot: acknowledge it only after the host has written, reopened, and verified the exact revision according to its own storage contract. No two runtime identities may write or acknowledge the same durable revision.

Existing mGBA records stay attached to whatever mGBA identity currently owns them. The exact key shape is unknown until authorized source review. Do not alias, redirect, or select those records based on console label, matching content alone, equal extent, or inferred format similarity. New-session runtime selection must be explicit. A runtime, profile, content, build, or snapshot-format mismatch fails closed before applying a save or snapshot, and a refusal must leave the selected durable record unchanged.

## Process and trust boundary

LibFuturo's accepted deployment links selected trusted native core libraries into the host process. The core shares that process's address space and can affect the host through memory corruption, termination, or other native behavior. LibFuturo's API boundary, opaque snapshot bytes, or a test that denies access to a path does not sandbox the core or isolate a crash. This is the trust model for the qualified SDK route; it says nothing about Playstead's current process topology.

A worker is not selected by default. If an evidenced containment requirement changes that choice, a later design must specify and test all of the following before implementation:

- An operating-system policy that names allowed and denied resources, permissions, and escape assumptions.
- A versioned, bounded IPC contract with validation, ownership, cancellation, and incompatible-version behavior.
- Worker start, stop, restart, timeout, resource-limit, and hung/crashed-process lifecycle rules.
- Failure semantics that identify what the host reports and which machine/session state remains usable.
- Host-owned persistence rules so a worker cannot silently become the durable-record owner or acknowledge an unverified write.
- Injected worker-crash, malformed-message, resource-denial, and policy-enforcement evidence on the actual target.

Until that evidence exists, describe a worker only as a proposed process boundary, not as a proven sandbox.

## Migration policy

v1.4 prohibits automatic mGBA-to-LibFuturo battery-save conversion, snapshot conversion, record aliasing, and runtime migration. No current evidence supplies a compatible format or a converter. Keep the original record and its existing runtime association available.

Any later migration proposal must be separately authorized and must:

1. Name exact source and target runtime, core/build, profile/effective configuration, content, and state-format identities.
2. Retain the original mGBA save or snapshot and its acknowledgment unchanged while conversion is attempted; write the result as a new target-owned record.
3. Reject unknown, malformed, unsupported, or mismatched inputs before changing either selected record or active runtime.
4. Close and reopen the converted record through the exact target runtime, then verify it against an independent oracle before acknowledging or selecting it.
5. Demonstrate rollback to the preserved source route and report an actionable result when conversion or verification fails.

Passing these gates would support a separate decision; it would not make conversion automatic or establish a general cross-runtime format.

## Later implementation gates

Before any Playstead implementation milestone, obtain separate authorization for a read-only review of its current source and data model. Record the inspected Playstead version/commit, the exact mGBA package/core build and state identity, current record keys and ownership, process topology, and real session entry points. Until that review, each is unknown; the source links above are not substitutes.

The proposed first user journey is intentionally limited: explicitly create a new session under the LibFuturo runtime for a selected supported profile and exact content; write a battery save and a whole-machine snapshot to distinct LibFuturo namespaces; close the session; reopen it; and verify both records remain bound to the same exact runtime/content identity. The journey must not open, overwrite, alias, or migrate an existing mGBA record. Exact Playstead screens, commands, package versions, and source entry points remain unknown pending review.

Require a bounded consumer run using the exact relocated installed LibFuturo package and generated or licensed content. Include wrong-runtime and wrong-content save/restore controls, and demonstrate that each refusal preserves the chosen record and acknowledgment. Bind evidence to the source/build, installed package, profile/configuration, content fixture/license, consumer executable, and result reports. Limit the claim to the exact executed profile and target.

The evidence may change the recommendation as follows:

- **mGBA-only:** no named user outcome needs LibFuturo, source review shows the integration boundary is not viable without changing protected behavior, or the bounded installed route cannot preserve existing records.
- **Additive LibFuturo:** source review confirms the boundary and a concrete user outcome, and the exact installed-consumer journey and negative controls pass while mGBA records remain untouched.
- **Migration:** a separate user requirement justifies it and a source/target-specific converter passes the preservation, refusal, reopen/verify, and rollback gates above.
- **Worker:** an evidenced process-level containment need cannot be met by the accepted trusted in-process model, and the OS-policy/IPC/lifecycle/persistence/failure contract passes its injected-failure evidence.

## Scope and non-claims

This v1.4 decision work changes LibFuturo planning/evidence documents only. It does not read or write a Playstead checkout, implement a runtime or selector, cut over a session, migrate user data, perform a live operation, publish a release, or claim Playstead adoption.

The evidence does not establish mGBA/GabbaBoy save or snapshot interoperability; broad Game Boy or game compatibility; stable cross-build or cross-core snapshot portability; crash, abrupt-exit, or power-loss durability; hardware behavior; or support for any unqualified profile or platform. It does not establish Playstead's current process, mGBA build, data model, or behavior. API opacity, in-process linking, and test-path denial are not isolation.
