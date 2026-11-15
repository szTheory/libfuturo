# GabbaBoy v1.5 CGB MBC5 Battery Save Pitfalls

**Workstream:** `gabbaboy`  
**Researched:** 2026-11-15  
**Confidence:** HIGH for the accepted boundaries and existing seams; runtime behavior still needs this milestone's qualification.

## Critical pitfalls

### Admit a broader CGB cartridge than the selected fixture

**What goes wrong:** A generic “MBC5 with battery” check accidentally admits rumble type `$1E`, larger ROM or RAM geometry, other battery mappers, or unsupported execution modes.

**Why it happens:** The pinned core accepts more MBC5 shapes than LibFuturo intends to qualify. A successful core probe alone is not the product support policy.

**Prevention:** Scope the adapter and qualification to one generated type `$1B`, 32 KiB ROM, 8 KiB battery-RAM cartridge: ROM-size code `$00`, RAM-size code `$02`, native CGB header flag `$80`, exact image length and valid checksum. Require the CGB-CPU-E profile, battery flag and 8,192-byte core extent. Reject rumble, RTC, wrong type, mode, size or extent before replacing the currently loaded guest.

**Warning signs:** Admission predicates check only `HAS_BATTERY`, RAM size or mapper family; CGB and DMG use the same identity; negative controls leave any neighboring topology accepted.

**Phase to address:** Phase 6 — adapter admission, fixture boundaries and refusal matrix.

### Reuse DMG media identity for CGB battery data

**What goes wrong:** A host save written for a DMG MBC5 guest can be restored into a CGB guest because both expose an 8 KiB span and share a mapper label.

**Why it happens:** Media extent and mapper type do not encode the selected machine profile. The current committed adapter has `gabbaboy-dmg-mbc5-battery-v1`; its CGB admission path is ROM-only.

**Prevention:** Give this CGB route a distinct, versioned media identity and bind it in the host envelope and source/installed reports with the profile, configuration, core build, fixture and extent. Reject wrong-profile and DMG identities before import. Keep guest generation as a guest-change token, distinct from the host save revision and durable acknowledgment.

**Warning signs:** Import tests cover only byte count; records omit profile or media identity; CGB and DMG records are interchangeable in a negative control.

**Phase to address:** Phase 6 — identity contract and save-envelope refusal tests.

### Use the export path as the oracle

**What goes wrong:** A wrong battery copy or RAM offset passes because the expected bytes were generated from the same core output being checked.

**Why it happens:** A round-trip test can prove self-consistency without proving that all guest-visible RAM bytes reached the public host boundary correctly.

**Prevention:** Use deterministic generated guest writes and a separate literal or independently computed 8,192-byte oracle. Check every byte on copy, including erased startup bytes and changed regions; independently verify imported bytes before positive guest work. Keep fixture generation, expected values, and result validation from sharing the same producer logic.

**Warning signs:** Tests compare export with a second export, use the core API to construct the expected payload, or sample only a small prefix of the extent.

**Phase to address:** Phase 6 — independent fixture/oracle and full-span consumer cases.

### Restore after guest execution has started

**What goes wrong:** The first frame or instruction runs against erased RAM, then imported progress overwrites or inconsistently merges with current guest state.

**Why it happens:** Hosts may initialize the emulator before asynchronous save lookup or import completes, and a same-process test can hide ordering mistakes.

**Prevention:** In a fresh process, load the exact ROM, validate the complete host record, import its battery bytes, then prove restoration before the first positive advance. Assert guest progress afterward and make a deliberately late import refusal or ordering control observable.

**Warning signs:** The test imports after one advance, checks only that load succeeds, or uses one process for both save and restore.

**Phase to address:** Phase 6 — source and relocated-installed fresh-process resume flows.

### Mutate live state or replace the prior save before validation succeeds

**What goes wrong:** A corrupt, foreign, stale or wrong-sized save partially changes guest RAM, or a failed replacement loses the previously valid durable save.

**Why it happens:** Validation and mutation share a streaming path, or replacement is tested only on success. Identity mismatch is especially easy to miss when mapper and payload length match.

**Prevention:** Validate profile, configuration, media identity, exact extent, envelope/version and payload digest before import. Use the public core's exact-size all-or-nothing import contract and verify failure preserves live guest state. Keep the prior host record until successful replacement; include a controlled pre-rename failure that proves recovery. Do not infer crash or power-loss durability from this control.

**Warning signs:** A negative test checks only the return status; failure leaves no post-check of RAM and prior save; an I/O failure is injected after the old file was already discarded.

**Phase to address:** Phase 6 — refusal preservation and bounded replacement-recovery cases.

### Treat emulator or DMG results as CGB battery evidence

**What goes wrong:** Existing MBC5 emulator tests or DMG save qualification are cited as proof of CGB battery persistence.

**Why it happens:** They share the cartridge family or public media API, but may not write the tested battery RAM in CGB mode. The v1.4 CGB route explicitly qualified ROM-only fixtures.

**Prevention:** Qualify the new generated native-CGB battery fixture through the CGB adapter and public consumer. Retain DMG MBC1/MBC5 and CGB ROM-only scenarios as compatibility regressions, separately labeled. Bind reports to the exact current LibFuturo source, pinned GabbaBoy source, fixture, installed package and target.

**Warning signs:** The required-result inventory has no CGB battery row; an installed route lacks the new fixture; a report points to DMG-only evidence or a prior source fingerprint.

**Phase to address:** Phase 6 — source/installed acceptance inventory and evidence identity.

## Moderate pitfalls

| Pitfall | Prevention |
|---|---|
| Claim broader MBC5 banking from a 32 KiB ROM | Describe only the exact tested type, geometry, profile, fixture and target; this image does not exercise larger ROM or RAM banks. |
| Treat `guest_generation` as a durable host-save revision | Keep guest-change detection separate from consumer-owned save version, write/rename outcome and durable acknowledgment. |
| Let relocation tests alter live checkout/build permissions | Use the approved per-process deny profile or isolated scratch fixtures; never chmod the shared checkout or build tree. |
| Discover a compile/interface error only after a several-minute native route | Compile the changed consumer object and run cheap fixture/header/media preflights before the canonical suite; record the first failing stage and resume the scoped route once after repair. |
| Add CI jobs or caching based only on one slow local run | Keep the existing route until timings identify recurring avoidable work and a measured change improves it. |

## Looks done but isn't

- [ ] The core accepts the header: additionally verify LibFuturo's CGB admission policy accepts only the scoped type/size/profile combination.
- [ ] A media export succeeds: additionally compare all 8,192 bytes with the independent oracle and verify the CGB-specific identity.
- [ ] A save file parses: additionally prove invalid identity/digest/extent leaves both live guest RAM and the prior saved record unchanged.
- [ ] Same-process restore works: additionally restore in a fresh process before its first positive advance.
- [ ] Source consumer passes: additionally qualify the relocated installed consumer and bind both reports to the same source and fixture identity.
- [ ] CGB compatibility playback passes: additionally exercise one actual CGB battery-backed fixture; ROM-only CGB results do not cover it.

## Evidence and limits

The pinned GabbaBoy v0.3.0 source/documentation lists MBC5 type `$1B` as battery-backed and provides caller-buffered battery size/copy/import APIs. Its CGB profile uses header `$143` to choose native or compatibility mode and rejects PGB-flagged execution. These facts establish core capability, not LibFuturo qualification. The exact-source dependency is under `build/gabbaboy/_deps/gabbaboy-src`; it is evidence only and must remain read-only.

The current committed adapter admits CGB ROM-only content and has a separate DMG MBC5 battery identity. Its DMG MBC5 save route provides the closest existing consumer pattern; v1.2/v1.3 qualification reports establish DMG save/restart behavior only. The v1.4 audit passed its CGB playback scope but explicitly left CGB battery saves deferred. At research time, `src/gabbaboy_adapter.c` is committed, while the shared worktree has dirty CGB consumer/fixture/support-document edits. Treat those edits as experiments until committed and source/installed evidence binds to them; do not derive the milestone baseline from their behavior.

This research ran no build or tests. Runtime acceptance, fixture/oracle correctness, refusal preservation and installed relocation remain for the milestone's phase checks. The evidence target remains the selected local macOS arm64 software route; this does not establish game-library, hardware, other-platform, hosted, crash or power-loss behavior.

## Sources

- [v1.4 audit](../../milestones/v1.4-MILESTONE-AUDIT.md) and [v1.4 requirements](../../milestones/v1.4-REQUIREMENTS.md)
- [v1.3 research summary](../v1.3-mbc5/SUMMARY.md) and [v1.3 qualification](../../milestones/v1.3-phases/04-dmg-mbc5-battery-save-consumer-proof/04-QUALIFICATION.md)
- [v1.2 qualification](../../milestones/v1.2-phases/03-dmg-battery-save-consumer-proof/03-QUALIFICATION.md)
- Committed [adapter](../../../../../src/gabbaboy_adapter.c) and [public C API](../../../../../include/libfuturo/libfuturo.h)
- Pinned GabbaBoy v0.3.0 [`gabbaboy.c`](../../../../../build/gabbaboy/_deps/gabbaboy-src/src/core/gabbaboy.c), [`gabbaboy.h`](../../../../../build/gabbaboy/_deps/gabbaboy-src/include/gabbaboy/gabbaboy.h), and [`cartridge-and-saves.md`](../../../../../build/gabbaboy/_deps/gabbaboy-src/docs/cartridge-and-saves.md)

---
*Pitfall research for: GabbaBoy v1.5 CGB MBC5 battery save persistence*
*Researched: 2026-11-15*
