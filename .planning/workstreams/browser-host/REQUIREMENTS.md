# Requirements: libfuturo Browser Host

**Milestone:** v2.2 Firefox Browser Host Qualification  
**Defined:** 2026-11-12  
**Core Value:** A core and host can integrate correctly from explicit, testable rules, with predictable ownership, timing and failure behavior.

## v1 Requirements

### Firefox Browser Consumer

- [ ] **HOST-10**: A host integrator can load the relocated Muhtari v0.12.0/API 8 browser consumer in one pinned Firefox release on Linux/amd64 and exercise the existing NTSC and PAL profiles through the public LibFuturo boundary, preserving the same rendering, cadence, audio, input, lifecycle, and save behavior established by the Chrome route.

### Qualification and Evidence

- [ ] **VERIFY-05**: The unfiltered Firefox qualification route executes all eight required browser scenarios against the relocated consumer in one attempt, with no skipped scenarios or automatic retries; each scenario retains an independent behavioral oracle and any engine-specific automation detail does not weaken the product outcome.
- [ ] **VERIFY-06**: Firefox evidence binds the exact LibFuturo source/build, Muhtari release/source, profile/configuration, generated fixture, relocated consumer and served artifact digests, Firefox and driver versions, Linux/amd64 execution image, scenario results, and final validator result; the validator rejects missing, failed, skipped, cancelled, mismatched, or stale evidence.

### CI and Guidance

- [ ] **CI-02**: The canonical browser package route can run the full Firefox qualification in recurring Linux CI while preserving the existing Chrome route; a hosted pass is accepted only when the exact tested source commit, authorized ref, workflow, and artifacts match, and absent source/ref binding remains visibly pending.
- [ ] **DOC-04**: Browser guidance distinguishes the exact pinned Chrome and Firefox qualification rows, their verified profiles and targets, and all remaining browser/platform limits; it makes no Safari, mobile, hardware, or broad browser-portability claim.

## Future Requirements

### Additional Browser Targets

- **BROWSER-01**: Qualify Safari/WebKit, an additional Firefox release, another operating system, or a mobile browser through a separately scoped exact consumer route and repeatable evidence.
- **BROWSER-02**: Add new browser-host product behavior only when a concrete player or integrator gap is identified.

## Out of Scope

| Feature | Reason |
|---------|--------|
| Safari/WebKit or iOS browser qualification | Requires a separate macOS/device route, serving boundary, and automation setup; this milestone isolates the browser engine on Linux/amd64. |
| A general browser/OS support matrix | This milestone qualifies one exact Firefox release and preserves the existing Chrome row. |
| Public API/ABI, core version, profile, save schema, snapshot, or runtime behavior changes | The selected work is a browser-test and qualification expansion; product changes require a demonstrated defect and separately accepted scope. |
| A new runtime dependency | The browser consumer and application runtime are unchanged. A test-only dependency requires a concrete reliability or maintenance benefit. |
| Scenario retries, smoke-as-support claims, broad caching/sharding, or duplicate build jobs | Preserve the current fail-closed evidence quality and measure the critical path before changing infrastructure. |
| Hardware, retail-game, other core/profile, cross-build, mobile, release, tag, or publication claims | None is supported by the selected fixtures, target, or current release gates. |

## Traceability

| Requirement | Phase | Status |
|-------------|-------|--------|
| HOST-10 | Phase 8 | Pending |
| VERIFY-05 | Phase 8 | Pending |
| VERIFY-06 | Phase 9 | Pending |
| CI-02 | Phase 9 | Pending |
| DOC-04 | Phase 9 | Pending |

**Coverage:** 5 requirements; 5 mapped exactly once; 0 unmapped. Phase 8 owns 2 requirements; Phase 9 owns 3 requirements. All remain pending execution and verification.

---
*Requirements defined: 2026-11-12 after the Firefox second-engine selection and three-role feasibility review.*
