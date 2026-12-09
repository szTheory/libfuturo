# Machine-state successor review context

Prepared 2026-11-05 from the active LibFuturo GSD questioning response and a bounded read-only review of current project and consumer evidence. This supplements the older 2026-11-05 v1.5 proposal context; that earlier note's suggested v1.5 outcome was not selected. v1.5 instead shipped battery-backed snapshot and save-recovery proof.

## Review result

The current recommendation—battery-free, same-build snapshot restore in a fresh process—is well supported for the next machine-state workstream milestone. It closes the remaining process/instance boundary while reusing the exact Nesturbator route already qualified in v1.4/v1.5. It is a machine-state workstream choice, not a product-wide priority change.

The LibFuturo product roadmap still puts the NES-through-LibFuturo release route and HOST-05 audio metadata guard in Immediate. Fresh-process restore is Near. Muhtari API 8 profile requalification is Mid, promoted by a named adopter need or a specific cross-core question. Keep those placements and gates separate when updating the roadmap.

The current Muhtari profile remains API 7; released Muhtari v0.11.1 provides API 8 and state format 1, but API availability is not a LibFuturo consumer qualification. A targeted current Playstead production-source search found no LibFuturo API use. Do not claim that this milestone qualifies Playstead adoption or its exact-Continue workflow.

## Acceptance boundaries to preserve

1. **Fresh-process identity:** Replace the same-process/same-instance/same-successful-load-session rule with an explicit stable identity policy. Bind the envelope and restore decision to the exact LibFuturo envelope/build, core source/build and native state format, profile, effective configuration/options, and exact loaded content digest. The current per-instance successful-load epoch is not a process or content identity.
2. **Discriminating refusal control:** Include a different ROM with the same byte length and otherwise matching profile/configuration. Prove it is rejected before the new receiving machine changes; an extent-only check cannot distinguish it. Keep corruption, truncation, wrong build/profile and refusal-preservation controls.
3. **Orderly restart proof:** Process A captures caller-owned snapshot bytes and a host-managed checkpoint; after A exits, process B creates a fresh instance, loads the exact same content/configuration, restores, and matches independent literal frame/tick/video/audio expectations through source and relocated installed consumers. State whether the host checkpoint write was successfully closed and reopened.
4. **Durability wording:** The API owns snapshot bytes; host file I/O and storage policy remain host work. Qualify the promised orderly close/reopen path only. Do not imply crash/power-loss safety, fsync durability, cross-build portability, or a durable format unless those properties are explicitly designed and separately evidenced.
5. **Battery boundary:** Keep this first fresh-process route battery-free. v1.5's battery-backed same-instance media/save recovery proof does not qualify battery-backed restore across processes.
6. **Roadmap boundary:** The v1.3 NES release/package/profile/scenario gate remains blocked and separate; neither state milestone closes it. Do not move v1.3 or HOST-05 out of Immediate because this machine-state milestone is selected. Do not standardize shared core signatures, ABI or state format without measured adapter friction.

## Project source trail

- `.planning/workstreams/machine-state/STATE.md`, `MILESTONES.md`, and the archived v1.4/v1.5 requirements and audits: delivered scope and exact route limits.
- `.planning/PRODUCT-ROADMAP.md`: Immediate, Near and Mid ordering and promotion triggers.
- `docs/contract.md` (LC-SNAPSHOT-03–05) and `src/nesturbator_adapter.c`: current instance/session rule and envelope fields, including content extent and per-instance epoch.
- `docs/nesturbator-profile.md` and `cmake/NesturbatorProbe.cmake`: exact qualified Nesturbator mapping.
- `docs/muhtari-profile.md`, `cmake/MuhtariProbe.cmake`, and the released Muhtari API header: API 7 current profile versus released API 8 availability.

The milestone audit's test counts and pass claims are project-recorded results. This review did not rerun tests, hosted CI, hardware, release, or sibling-project operations.
