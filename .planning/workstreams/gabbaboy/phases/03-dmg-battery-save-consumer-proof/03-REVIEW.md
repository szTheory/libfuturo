# GabbaBoy Phase 03 Review

## Scope and outcome

Reviewed the Phase 03 battery-media adapter, host-owned restart consumer, independent fixtures/oracles, source and installed evidence validators, public guidance, and the final local compatibility routes. The review used the plan's ASVS L1 threat model. No unresolved high- or critical-severity finding remains in the reviewed scope.

The public contract still exposes caller-owned media bytes and native generation only. The host envelope, filesystem staging, selected-save acknowledgment, and restart sequence are confined to the test consumer; they do not add a public save format or imply process isolation for the trusted in-process core.

## Review findings and fixes

1. **Package-mode scratch input omitted an included helper.** The package-mode test copied `gabbaboy_session.c` without its `nesturbator_save_fixture.h` include. Added that helper to the scratch input copy list. The focused `gabbaboy_package_modes` CTest then passed.
2. **Current evidence checks were stale or did not match the emitted route facts.** Updated the installed GabbaBoy test count to 14, aligned the identity-control marker with its two malformed-field cases, made the source executable report use its relative artifact reference, and reconciled duplicated source inventory entries. The validator now resolves that relative reference against the source root for command matching.
3. **Execution evidence did not attribute build IDs to the tests that emitted them.** The source route now requires one build-ID marker in its session test. The installed route requires one in each of its session and unsanitized-link tests. Result-control fixtures now model CTest sections and exercise the same attribution rule.

These fixes were followed by the focused evidence preflight and both final canonical routes. The final required-result validator accepted every required row.

## Security and correctness review

- Admission is limited to the selected DMG ROM-only image and MBC1 battery cartridge type `0x03`, ROM-size code `0x00`, RAM-size code `0x02`; unrelated mapper, RAM, RTC, CGB battery, and malformed/oversized content paths remain rejected.
- Media copies are independent caller-owned buffers. Import checks content/media identity and exact extent, rejects stale generation or post-advance use, and does not change native generation for byte-identical imports.
- The test consumer validates envelope framing, version, sizes, full content/profile/configuration/media identity, and payload digest before importing. Reads are bounded and require the expected regular-file contents.
- The save/restart journey stages before rename and acknowledges only after reopen/decode verification. Its selected injected partial-write failure occurs before rename and preserves the previous selected bytes and acknowledgment. This is an orderly process-restart test, not a crash or power-loss guarantee.
- The oracle checks the complete 8,192-byte media span against independent literals; progress, tail, and identity corruptions are negative controls.
- Evidence validators pair exact reports, inventories, JUnit, process facts, route identities, and required-result rows. Source and installed routes are checked separately. Public header/API layout did not change in this plan.
- Native core code remains trusted in-process code. The tests do not provide a sandbox or fault containment boundary.

## Residual limits and review disposition

Qualification is limited to the pinned GabbaBoy v0.3.0 source on local macOS arm64, generated fixtures, the source consumer, and the relocated installed package. CGB execution compatibility remains separately covered and ROM-only; this review adds no CGB persistence claim. RTC catch-up, other cartridge topologies, snapshots, broad retail-game behavior, hardware, other platforms, crash/power-loss recovery, hosted CI, and release qualification remain outside scope.

The plan's fallback flags remain unresolved: 18 spec-less assumption rows (six in Plan 03-01, six in 03-02, five in 03-03, one in 03-04), three descriptor-less scope/ownership/qualification prohibitions, and the unclassified `DOC-03` fallback projection. Passing exact requirement checks does not resolve or recategorize those records.

**Disposition:** no unresolved high/critical issue; proceed with the bounded local qualification recorded in [03-QUALIFICATION.md](./03-QUALIFICATION.md).
