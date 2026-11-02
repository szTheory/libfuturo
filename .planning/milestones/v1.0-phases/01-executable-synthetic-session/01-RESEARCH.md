# Phase 01: Executable Synthetic Session - Research

**Researched:** 2026-10-31  
**Domain:** Native C core/host contract, synthetic conformance, macOS arm64 builds, pinned C integration and CI  
**Confidence:** MEDIUM — primary sources were reviewed; runtime feasibility remains untested.

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions

#### Native profile and CI
- **D-01:** macOS arm64 is the first required native qualification profile. Do not imply support for Linux or other rows until they are separately selected and exercised.
- **D-02:** Provide one canonical local verification command and have project CI invoke that command for the selected profile. The CI provider and exact runner/toolchain pin are planning decisions; estimate any hosted-runner cost from the actual provider and account before wiring it.
- **D-03:** The maintainer is willing to use GH CLI to create and upload the public `szTheory/libfuturo` repository when Phase 1 code and CI configuration are concrete and ready for review. Do not create or upload the remote during this discussion.

#### Public core-host contract
- **D-04:** Keep the public surface C-compatible and experimental, with opaque owned instances and serialized calls per instance. Do not promise a stable binary plugin ABI, isolation, or universal compatibility from the first SDK.
- **D-05:** Preserve each profile's declared guest-time unit and input sampling point. Report actual progress, stop reason, and permitted atomic-quantum overshoot; a guest-work bound is not a wall-time guarantee. The synthetic profile may use a simple named test unit, while the first real profile remains frame-oriented. Do not impose universal frame or cycle precision.
- **D-06:** Describe audio/video with explicit per-profile format and extent/layout metadata, using bounded host-owned buffers. Support the formats needed by the selected profile rather than promising a universal format set across all cores. Exact first-profile formats, capacities, and record layouts belong in planning and adapter research.
- **D-07:** Reject invalid or undersized output buffers before guest work begins and preserve guest progress/state. If an operation can otherwise stop partway through, report exact actual progress and its stop reason.

#### Synthetic session and verification
- **D-08:** Use one small deterministic input sequence and independently stated expected progress, stop reason, audio/video, and persistent-media results. Expected values must not be derived from the same routine that produces the result.
- **D-09:** Exercise cleanup after a controlled partial-initialization failure and representative invalid and buffer-boundary requests through the public boundary. Include one deliberately wrong expected value to demonstrate that a consequential assertion detects the fault; do not build a general fault-injection framework without a demonstrated need.
- **D-10:** Phase 1's synthetic persistent-media result is an in-memory guest result, not proof of host durability. Fresh-process save recovery and failed durable writes remain Phase 3 work. The full installed and relocated consumer journey remains Phase 4 work.
- **D-11:** Keep the example and verification path free of unnecessary runtime and test-framework dependencies. Prefer small project-owned helpers when they are simpler; retain provenance, license, and maintenance ownership for copied code. Do not add a UI/device library to the core boundary.
- **D-12:** The C example uses public SDK declarations. Keep the full installed/relocated package test at its Phase 4 acceptance boundary; do not let packaging work displace the Phase 1 synthetic session and real-core probe.

### the agent's Discretion
- Choose the exact deterministic input sequence, output values, test unit, representative invalid request, small helper implementation, and first-profile byte formats during research/planning. Keep them explicit, bounded, reproducible, and independently checked.
- Select the build/test tooling and pinned toolchain during planning. Add a dependency only for a concrete correctness, security, portability, or maintenance benefit that outweighs its ongoing cost.
- The bounded nesturbator probe must use a declared public pin/package and only the required library target. Record an unavailable public pin or API blocker immediately; synthetic success does not satisfy the real-core gate. Do not change another repository or invoke its stopped CI/campaign work.

### Deferred Ideas (OUT OF SCOPE)
- Phase 2 completes the real-core session and defined failures.
- Phase 3 proves durable game progress across fresh processes and failed host writes.
- Phase 4 completes the installed, relocated consumer journey and full conformance/automation aggregation.
- Browser play, player UI, plugin loading, isolation, additional support rows, and public qualification claims remain separately scoped or evidence-gated.
</user_constraints>

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|------------------|
| SPEC-02 | An adopter can identify which contract surfaces are experimental and distinguish source API, binary ABI, core behavior, persistent-media and snapshot compatibility claims. `[VERIFIED: .planning/REQUIREMENTS.md:14-14]` | Document experimental status and keep the API, ABI, behavior, persistent-media and snapshot claims distinct. |
| SDK-01 | A host author can compile a C consumer against the public SDK without implementation-private headers, language-specific objects or UI/device-library types crossing its interface. `[VERIFIED: .planning/REQUIREMENTS.md:15-15]` | Compile a standalone C consumer using public headers only. |
| CORE-01 | A host can query core/build identity, supported baseline capabilities and applicable numeric limits, with unsupported capabilities reported explicitly. `[VERIFIED: .planning/REQUIREMENTS.md:19-19]` | Synthetic identity/capability/limit query, including explicit unsupported. |
| CORE-02 | A host can create, use and destroy an owned instance under documented serialized-call rules, including cleanup after partial initialization failure. `[VERIFIED: .planning/REQUIREMENTS.md:20-20]` | Opaque ownership, serialized calls and one controlled cleanup failure. |
| CORE-04 | A host can supply logical controller input and determine its declared sampling/ordering semantics for the selected profile. `[VERIFIED: .planning/REQUIREMENTS.md:22-22]` | Fixed input sequence and declared synthetic sampling point. |
| CORE-05 | A host can request bounded guest work and receive the declared time unit, actual progress, stop reason and any permitted atomic-quantum overshoot. `[VERIFIED: .planning/REQUIREMENTS.md:23-23]` | Named synthetic unit and independent progress/stop/overshoot expectations. |
| CORE-06 | A host can consume software video with sufficient format, dimensions, stride/extent and ownership/lifetime information to interpret the produced output correctly. `[VERIFIED: .planning/REQUIREMENTS.md:24-24]` | Explicit format/extent/lifetime and short-buffer rejection before progress. |
| CORE-07 | A host can consume bounded audio output with explicit encoding, rate, channels/layout, produced count and ownership/lifetime. `[VERIFIED: .planning/REQUIREMENTS.md:25-25]` | Declare compact PCM metadata/capacity and assert literal samples/count. |
| CONF-01 | An integrator can run a small synthetic core through the same public host boundary to obtain prescribed input, execution, A/V and persistent-media results. `[VERIFIED: .planning/REQUIREMENTS.md:37-37]` | End-to-end vector with independent input/progress/stop/A/V/media oracle. |
</phase_requirements>

## Summary

On 2026-10-31 GitHub's latest-release API reports nesturbator v0.1.12, published at 15:12 UTC, marked immutable, at source commit 2338608ab184f040620a30d17756f5e06a42d4e3. `git ls-remote` returned the same commit for tag v0.1.12. The tag's source declares MIT licensing. The release lists a macOS arm64 library archive and SHA-256. These are source/release observations, not proof of a successful build or run. [CITED: [release API](https://api.github.com/repos/szTheory/nesturbator/releases/latest), [tagged source](https://github.com/szTheory/nesturbator/tree/2338608ab184f040620a30d17756f5e06a42d4e3), [license](https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/LICENSE)]

Use the full source commit in CMake FetchContent. The tagged CMake project requires 3.25 and C17, builds a static library, and returns early when embedded; its top-level runner, libretro, tools, tests and release packaging are not added to the embedded project. This is a scoped path for the feasibility probe that avoids upstream tests/campaigns. [CITED: [tagged CMakeLists.txt](https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/CMakeLists.txt#L1-L13), [CMake FetchContent docs](https://cmake.org/cmake/help/latest/module/FetchContent.html)]

Recommend C17, CMake/CTest, one `./scripts/check.sh`, and GitHub Actions on the standard macOS 15 arm64 runner. Keep the early core probe to building/linking and optionally creating/destroying an instance; cartridge execution, A/V and saves belong to later acceptance. No upstream build, test, campaign, hardware run or sibling edit occurred.

## Project Constraints (from AGENTS.md)

- C-compatible public surface, opaque owned instances, serialized calls, explicit guest time/input/ownership/lifetime/errors/limits, bounded host-owned buffers and preflight rejection. `[VERIFIED: AGENTS.md; .planning/phases/01-executable-synthetic-session/01-CONTEXT.md]`
- Keep core semantics separate from UI/devices/accounts. Selected cores are trusted in-process dependencies; do not claim isolation or crash containment. `[VERIFIED: AGENTS.md; .planning/PROJECT.md]`
- Synthetic proof does not replace the real-core gate. No sibling-repo changes, private sibling paths or stopped upstream CI/campaign invocation. `[VERIFIED: AGENTS.md; .planning/STATE.md; .planning/ROADMAP.md]`
- Use this checkout and declared public dependencies. Exclude credentials, private saves and commercial ROM/BIOS bytes; use generated/licensed fixtures and preserve rights/notices. Apache-2.0 is planned for original code, not yet applied. `[VERIFIED: AGENTS.md; .planning/REQUIREMENTS.md]`
- One canonical local/CI command; test consumer-visible success/error/boundaries and report unrun/failed/unsupported evidence distinctly. Prefer agent-run checks over user-run tests. `[VERIFIED: AGENTS.md; .planning/WORKFLOW.md; docs/bootstrap/verification.md]`
- Do not create/upload a remote during this research. Public repository action is conditioned on concrete code and CI ready for review. `[VERIFIED: .planning/phases/01-executable-synthetic-session/01-CONTEXT.md:21]`

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|------------|--------------|----------------|-----------|
| Public declarations and compatibility notes | SDK contract | C host example | Defines the consumer-facing rules. |
| Identity, capabilities, limits, lifecycle, input and synthetic time | Synthetic core through SDK | C host | Core owns profile state/semantics; host supplies input and bounds. |
| Bounded A/V and synthetic persistent media | Synthetic core and SDK | Host buffers | Core produces; host owns capacity/lifetime and interprets metadata. |
| Oracle/failure calibration | Test layer | Public C host | Assertions compare output to independent constants. |
| Nesturbator source/build/link | Build system and adapter boundary | Core library | Pinned source target links statically in-process. |
| CI result/profile evidence | GitHub Actions | Canonical local script | CI invokes the same script and records target identity. |

No browser/frontend/database/UI tier applies to this native phase.

## Standard Stack

### Core

| Component | Version/pin | Purpose | Why use it |
|-----------|-------------|---------|-------------|
| C and Apple Clang | C17 | SDK, synthetic core, host and tests | Matches the public C contract and macOS arm64 profile. |
| CMake | 3.25 minimum for nesturbator | Configure/build native targets | Required by tagged upstream CMake project. |
| CTest | Bundled with CMake | Run native assertion executables | Avoid a separate test framework dependency. |
| nesturbator | v0.1.12, SHA 2338608ab184f040620a30d17756f5e06a42d4e3 | Bounded library probe | Current public release and embedded static C target. |

### Supporting

| Component | Version/pin | Purpose | When to use |
|-----------|-------------|---------|-------------|
| GitHub Actions standard macOS runner | `macos-15` | Initial native CI profile | macOS arm64 is the required profile. |
| Plain C assertions/literal vectors | Project-owned | Oracle and negative control | Keeps the dependency tree small. |

**Acquisition:** no package-manager dependency. Use FetchContent at the full public commit and link `nesturbator::nesturbator`; CMake recommends commit hashes for remote source. `[CITED: [CMake FetchContent](https://cmake.org/cmake/help/latest/module/FetchContent.html), [tagged target](https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/CMakeLists.txt#L55-L85)]`

Release asset `nesturbator-0.1.12-library-macos-arm64.zip` has API and official SHA256SUMS digest `8213d4c648a7ceac29cacc431066669f54e0b99412bbb7c3ba24aaf41711cc10`. It was not fetched or inspected. Prefer source; if the archive is chosen, verify its bytes and preserve its license before use. `[CITED: [release metadata](https://api.github.com/repos/szTheory/nesturbator/releases/latest), [SHA256SUMS](https://github.com/szTheory/nesturbator/releases/download/v0.1.12/SHA256SUMS)]`

### Alternatives Considered

| Instead of | Could use | Tradeoff |
|------------|-----------|----------|
| CMake/CTest and plain C assertions | Direct compiler commands or test framework | Direct commands duplicate build rules; a framework adds dependency cost. |
| Pinned source | Release archive | Archive checksum is public, but contents/runtime were not inspected. |
| Standard GitHub macOS runner | Other provider/larger/self-hosted runner | GitHub is the intended host; larger runners cost more and self-hosting adds maintenance. |

## Package Legitimacy Audit

No npm, PyPI or crates package is installed/recommended. The dependency is a public C source repository pinned by full commit and MIT license; the optional GitHub archive is checksummed but not fetched. Registry-specific legitimacy checks do not apply to this source dependency.

## Nesturbator Source Review: Pin and Seams

GitHub release v0.1.12 is marked immutable and identifies commit 2338608ab184f040620a30d17756f5e06a42d4e3; `git ls-remote` matched the tag to this SHA. Tagged source is MIT. `[CITED: [release API](https://api.github.com/repos/szTheory/nesturbator/releases/latest), [tagged LICENSE](https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/LICENSE)]`

At this pin, CMake requires 3.25, selects C17, exposes static target `nesturbator::nesturbator`, and adds upstream runner/libretro/tools/tests only for a top-level build. Embed it and link the library target; do not build upstream as top-level. `[CITED: [CMake source](https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/CMakeLists.txt#L1-L13), [target/early return](https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/CMakeLists.txt#L55-L153)]`

~~~cmake
include(FetchContent)
FetchContent_Declare(nesturbator
  GIT_REPOSITORY https://github.com/szTheory/nesturbator.git
  GIT_TAG 2338608ab184f040620a30d17756f5e06a42d4e3
)
FetchContent_MakeAvailable(nesturbator)
target_link_libraries(core_probe PRIVATE nesturbator::nesturbator)
~~~

This is unexecuted source guidance. Phase 1 may compile/link a libfuturo-owned C consumer and optionally create/query/destroy an instance. Do not load a cartridge or run frames; that starts the Phase 2 real-core session. This is static in-process use, not dynamic plugin loading. `[CITED: [CMake FetchContent](https://cmake.org/cmake/help/latest/module/FetchContent.html), [public instance API](https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/include/nesturbator.h#L309-L319)]`

### API mapping

| Seam | Source observation | Consequence |
|------|--------------------|-------------|
| Instance | Opaque handle, create/destroy, size-tagged config; instances described as independent. | Thin adapter; serialize calls; clean up allocation failures. |
| Input | Two NES button masks, sampled at start of run_frame; mid-frame updates apply next call. | Frame-oriented; no sub-frame claim. |
| Time | Frame number/ticks cumulative; ticks are half-master-clock periods and instructions can cross nominal target. | Do not infer per-call delta from cumulative ticks or claim arbitrary-cycle preemption. |
| Video | Caller-owned uint16 pixels; 256×240, pitch in pixels, minimum 256; no capacity field. | Declare format/dimensions/stride/extent; adapter guarantees at least pitch × 240 pixels. |
| Audio | Caller-owned mono signed-16 PCM, 48,000/1 rate, 798 or 799 samples/frame, count returned. | Capacity is samples; format/count/rate/layout explicit. |
| Preflight | Record size, video pointer/pitch and audio pointer/capacity checked before guest stepping. | Adapter checks video allocation; public short-buffer rejection preserves state. |
| Save | Core has no file I/O; get_memory returns writable core span, imported after load/before first frame. Pointer invalidates on unload/replacement load/destroy. | Copy to host memory; don't retain pointer or call it durable storage. |
| Generation | Counts guest CPU writes; host import/write does not increment. | Do not equate host restore with guest change. |

Sources: [header input/frame contract](https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/include/nesturbator.h#L188-L289), [frame preflight](https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/src/frame.c#L6-L37), [save contract](https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/include/nesturbator.h#L498-L541). `[CITED: official tagged source]`

## Architecture Patterns

### System Architecture Diagram

~~~text
C host -> public C SDK -> synthetic core -> bounded host-owned A/V buffers
  |             |                 |                 |
  +-- input     +-- ownership     +-- progress/stop/media
                                      |
                                      v
                           independent literal oracle

Pinned nesturbator source -> embedded CMake static target -> link/create probe
                                                         (no cartridge/frame run)
~~~

### Recommended Project Structure

Proposed, not existing paths:

~~~text
include/libfuturo/   public declarations
src/                 SDK and synthetic core
examples/synthetic/  public C host
tests/               literal vectors/oracle
scripts/check.sh     canonical command
.github/workflows/   macOS arm64 CI
~~~

### Pattern: Independent oracle

Keep input and expected progress/stop/A/V/media in a test-owned literal table. Do not compute expected values by calling the output routine. One bounded wrong-literal control must fail the same assertion path; no general fault-injection framework.

### Anti-Patterns to Avoid

- Synthetic success standing in for the real-core gate.
- Universal NES format/time claims or invented cycle precision.
- Calling native C API isolation or crash containment.
- Top-level upstream builds, tests/campaigns, copied upstream fixtures or private sibling paths.
- Expected values generated from the code under test.

## Don't Hand-Roll

| Problem | Don't build | Use instead | Why |
|---------|------------|-------------|-----|
| NES behavior for real proof | Another emulator/fork | Pinned nesturbator C library | One canonical machine; adapter maps public API. |
| Generic C test framework | Custom framework or new dependency | C assertions under CTest | Only a few deterministic tests are needed. |
| Test content rights | Downloaded ROM/BIOS or copied fixture | Authored generated data with provenance | Lawful and reproducible public checks. |
| Buffer safety | Unbounded/guessed extents | Explicit capacities and checked arithmetic | Pitch alone does not establish allocation length. |

**Key insight:** Keep the synthetic core simple; put rigor in the contract, independent oracle and negative controls.

## Generated Fixture and Independent Oracle

- Synthetic behavior needs no ROM/BIOS. Use generated, project-owned data with recorded source/generator inputs and identity.
- Keep the fixed logical-input sequence and expected progress, stop, video bytes, audio samples and in-memory media as literal test values in a separate translation unit/table.
- Recommended compact profile: named one-step guest unit, explicit input sample point, small row-major software image with full extent/stride, and mono signed-16 PCM with explicit rate/count. These are per-profile choices.
- Assert exact-capacity success, one-too-small rejection preserving progress/state, partial-init cleanup, a representative invalid request and a deliberately wrong expected literal.
- If a cartridge fixture is needed for the bounded probe, author a minimal generated NROM builder and record source/hash/inputs/rights. Keep actual cartridge/frame behavior for Phase 2.

Exact vector bytes and capacities remain planning choices, not source facts.

## Common Pitfalls

1. **Guest time versus wall time:** whole-frame calls, cumulative ticks and instruction overshoot do not provide arbitrary-cycle preemption or deadlines. Use a simple synthetic unit; document the later profile honestly. `[CITED: [tagged header](https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/include/nesturbator.h#L265-L289)]`
2. **Pitch versus extent:** upstream video has pitch but no capacity argument. Adapter must validate full allocation with checked arithmetic; public SDK must carry explicit extent. `[CITED: [header](https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/include/nesturbator.h#L220-L289), [preflight](https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/src/frame.c#L20-L36)]`
3. **Stale save pointers:** copy the core span to host memory and reacquire after invalidating calls; host import doesn't increment guest generation. `[CITED: [save API](https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/include/nesturbator.h#L498-L541)]`
4. **Top-level upstream build:** embeds only the library; don't configure upstream tools/tests or invoke stopped workflows. `[CITED: [CMake source](https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/CMakeLists.txt#L122-L153)]`
5. **Source metadata called runtime proof:** release hash and API docs do not prove build/link/run; record the bounded probe independently.
6. **Guessed CI cost:** static docs do not show actual owner plan/usage/visibility; gather account evidence before activation.

## CI Provider, Runner and Cost

Recommend GitHub Actions on standard `macos-15` arm64 for the intended GitHub repository. Current GitHub docs list standard macOS arm64 as 3-core M1 and standard runner compute as free/unlimited for public repositories. Private standard macOS usage is $0.062/min, first drawing on included compute; larger runners are billed for public repositories too. These are published rates, not an account-specific forecast. `[CITED: [runner specs](https://docs.github.com/en/actions/reference/runners/github-hosted-runners), [Actions billing](https://docs.github.com/en/billing/concepts/product-billing/github-actions)]`

Use `macos-15`, not the moving `macos-latest`, to hold OS major/architecture. The label does not freeze image/compiler patches. The official macos-15 arm64 image snapshot dated 2026-10-28 lists tool versions including CMake 4.4.3; record architecture, Clang, CMake, SDK and image version in CI logs. `[CITED: [runner reference](https://docs.github.com/en/actions/reference/runners/github-hosted-runners), [macOS 15 image snapshot](https://github.com/actions/runner-images/blob/macos-15-arm64/20261028.0489/images/macos/macos-15-arm64-Readme.md)]`

Before activation, gather destination visibility, personal/org owner, plan, remaining included compute, overage/payment/budget configuration, runner SKU, estimated minutes/run frequency and artifact/cache retention. These facts were not available here. Public repo + standard runner has no compute charge under current published rules; don't generalize to private staging, larger runners, storage or another provider. No remote was created.

Use one CI job that calls the canonical local script, minimal permissions and immutable action revisions. No CI timing evidence exists; caching/sharding is unmeasured.

## Environment Availability

Read-only local probe: Darwin/arm64; macOS 26.6.2; Apple Clang 21.0.1; CMake/CTest 4.4.3; Make 3.81; Ninja 1.13.2; Xcode/macOS SDK selected. No build/test ran. `[VERIFIED: local command output, 2026-10-31]`

| Dependency | Required by | Available | Version | Fallback |
|------------|-------------|-----------|---------|----------|
| Apple Clang/macOS SDK | Native C/arm64 | Yes | Clang 21.0.1; macOS 26.6.2 | Apple Command Line Tools provide Clang and SDK. |
| CMake | SDK/core build | Yes | 4.4.3; upstream minimum 3.25 | Declare/install CMake 3.25+ if absent. |
| CTest | Native assertions | Yes | 4.4.3 | Included with CMake. |
| Make/Ninja | CMake backend | Yes | 3.81/1.13.2 | Ninja need not become a dependency. |
| GitHub macOS arm64 runner | CI | Docs confirm `macos-15` | Image changes over time | Canonical local command; cost depends on account. |

Apple says Xcode/Command Line Tools include Clang and the macOS SDK; CLI development does not require full Xcode. `[CITED: [Apple Command Line Tools](https://developer.apple.com/documentation/xcode/installing-the-command-line-tools/)]`

## Validation Architecture

The config contains the exact line `"nyquist_validation": true,` `[VERIFIED: .planning/config.json:25]`, so include validation architecture. No build/test files exist yet; Plan 01 creates the harness/script in Wave 1, with infrastructure expansions in Waves 2–4 and gated hosted acceptance in Wave 5. No separate Wave 0 plan exists. `[CITED: START-HERE.md; .planning/phases/01-executable-synthetic-session/01-CONTEXT.md]`

### Test Framework

| Property | Value |
|----------|-------|
| Framework | CMake 3.25+ and CTest; plain C assertions |
| Config | CMake/test registration to add in Plan 01, Wave 1 |
| Quick run | `./scripts/check.sh` — proposed, not implemented/run |
| Full suite | `./scripts/check.sh` — same local/CI command, proposed |

Script should configure arm64, build SDK/synthetic consumer and embedded core target, then run CTest. It may include a minimal link/create/destroy smoke check, not cartridge/frame execution or upstream tests.

### Phase Requirements → Test Map

| Req | Behavior | Test | Command | Exists? |
|-----|----------|------|---------|---------|
| SPEC-02 | Experimental status/compatibility axes are clear | Docs review | `./scripts/check.sh` + review | No, Waves 1/2/4 |
| SDK-01 | Public C consumer compiles without private includes | Compile/smoke | `./scripts/check.sh` | No, Wave 1 |
| CORE-01 | Synthetic identity/capabilities/limits/unsupported | Contract | `./scripts/check.sh` | No, Wave 1 |
| CORE-02 | Lifecycle, serialization, partial-init cleanup | Contract | `./scripts/check.sh` | No, Waves 1/3 |
| CORE-04 | Input sampling/order | Contract | `./scripts/check.sh` | No, Waves 1/3 |
| CORE-05 | Literal progress/stop/overshoot | Contract | `./scripts/check.sh` | No, Waves 1/3 |
| CORE-06 | Video metadata/extent/lifetime/short buffer | Boundary | `./scripts/check.sh` | No, Waves 1/3 |
| CORE-07 | Audio format/rate/layout/count/capacity | Boundary | `./scripts/check.sh` | No, Waves 1/3 |
| CONF-01 | Public host matches independent session oracle | Integration | `./scripts/check.sh` | No, Waves 1/3 |

Add one invalid request, controlled init failure, preflight no-progress check and a wrong expected literal that demonstrably fails. Keep source build/link result separate from real-core session proof.

### Infrastructure by Plan Wave

- [ ] Wave 1 / Plan 01: public C declarations, compatibility notes, CMake, synthetic core, C host, CTest, canonical script, generated fixture and independent literal oracle.
- [ ] Wave 2 / Plan 02: full-SHA FetchContent and bounded core build/link/create/destroy probe; compatibility/seam notes.
- [ ] Wave 3 / Plan 03: partial-init cleanup, invalid/buffer-boundary cases and wrong-expectation control.
- [ ] Wave 4 / Plan 04: locally prepared macOS arm64 workflow invoking the canonical script and calibrated configuration checker.
- [ ] Wave 5 / Plan 05 acceptance gate: concrete review/account authorization, conditional publication/activation and actual successful hosted run. This creates no separate test foundation and cannot pass by local configuration inspection.

## Security Domain

ASVS targets web applications/services, so this is a scoped lens, not a native-C compliance claim. Current ASVS 5.0.0 V2 covers Validation and Business Logic. `[CITED: [OWASP ASVS](https://asvs.owasp.org/), [V2 chapter](https://github.com/OWASP/ASVS/blob/master/5.0/en/0x11-V2-Validation-and-Business-Logic.md)]`

| ASVS category | Applies | Handling |
|---------------|---------|----------|
| V2 Validation and Business Logic | Yes, narrowly | Validate record fields/ranges, capacity units and extent arithmetic before mutation. |
| V5 File Handling | No for synthetic path | Inputs are generated/in-memory; later media loading needs separate bounds. |
| V6 Authentication | No | No user auth. |
| V7 Session Management | No | No web sessions/credentials. |
| V8 Authorization | No | No account authorization. |
| V11 Cryptography | No | No crypto operation; CRC32 is not security. |

| Threat | STRIDE | Mitigation |
|--------|--------|------------|
| Stride × height/sample × byte overflow | Tampering/DoS | Checked arithmetic, explicit units, reject before guest work. |
| Malformed/oversized C records | Tampering/DoS | Validate sizes/ranges/limits at public boundary. |
| Partial-init leak/double free | DoS | Single cleanup path and controlled allocation-failure case. |
| Stale core pointers | Disclosure/corruption | Respect lifetime; copy into host-owned memory. |
| In-process core crash/corruption | DoS/tampering | Accepted trusted-core model; errors are not containment. |
| Mutable source/archive substitution | Tampering | Full commit pin; verify archive checksum if used. |

## State of the Art

| Old approach | Recommended approach | Impact |
|--------------|---------------------|--------|
| Mutable branch/tag ref | Full commit SHA | Auditable dependency identity. |
| Top-level upstream build | Embedded static library target | Avoids unrelated upstream targets/tests. |
| Universal format/time assumptions | Explicit profile formats and guest units | Prevents false capability/precision claims. |

No deprecation was identified. Recheck release, runner and billing docs before activation.

## Assumptions Log

No training-only technical facts are presented. Recommendations are labeled and runtime/account uncertainties remain open.

| # | Claim | Section | Risk if wrong |
|---|-------|---------|---------------|
| — | No `[ASSUMED]` claims | — | — |

## Open Questions and Evidence Limits

1. **Will exact pinned source build/link/create on arm64? — RESOLVED: execution-gate disposition, runtime unproven.** Plan 02 task 1 is the bounded arm64 compile/link/create/destroy acceptance gate for the exact full-SHA source. Header/CMake review is not runtime proof; a failed or unavailable pin remains a visible blocker and synthetic success cannot replace it. No upstream tests/campaigns are authorized.
2. **What will CI cost this account? — RESOLVED: account-gated disposition, actual billing facts unproven.** Plan 04 records actual repository visibility, owner plan, included usage, billing/budget/payment state, standard runner SKU and bounded run-volume estimate where authorized access allows. Plan 05 requires those actual-account facts and concrete maintainer approval before publication/activation. Published rates alone do not resolve this evidence; missing access/facts preserve the stop and Phase 1 remains incomplete until the required hosted job succeeds.
3. **Does the release archive contain the expected package? — RESOLVED: not applicable to the selected acquisition route.** Plans select full-SHA FetchContent source and do not use the release archive. Archive contents remain uninspected, with no archive/package qualification claim. Any later switch to the archive must reopen its checksum/content/license validation before use.

These markers close research question disposition only. They do not mark runtime/account evidence as proved or waive the Plan 02/05 acceptance gates.

No upstream/libfuturo build or test, cartridge/frame run, save round-trip, upstream campaign, hardware run, installed consumer or billing inspection occurred.

## Sources

### Primary (MEDIUM tier; `classify-confidence websearch --verified` returned MEDIUM)

- [nesturbator v0.1.12 release API](https://api.github.com/repos/szTheory/nesturbator/releases/latest), [tagged CMakeLists](https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/CMakeLists.txt), [public header](https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/include/nesturbator.h), [frame implementation](https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/src/frame.c), [license](https://github.com/szTheory/nesturbator/blob/2338608ab184f040620a30d17756f5e06a42d4e3/LICENSE), [SHA256SUMS](https://github.com/szTheory/nesturbator/releases/download/v0.1.12/SHA256SUMS).
- [CMake FetchContent](https://cmake.org/cmake/help/latest/module/FetchContent.html).
- [GitHub runner reference](https://docs.github.com/en/actions/reference/runners/github-hosted-runners), [Actions billing](https://docs.github.com/en/billing/concepts/product-billing/github-actions), [macos-15 arm64 image](https://github.com/actions/runner-images/blob/macos-15-arm64/20261028.0489/images/macos/macos-15-arm64-Readme.md).
- [Apple Command Line Tools](https://developer.apple.com/documentation/xcode/installing-the-command-line-tools/).
- [OWASP ASVS overview](https://asvs.owasp.org/), [V2 chapter](https://github.com/OWASP/ASVS/blob/master/5.0/en/0x11-V2-Validation-and-Business-Logic.md).

### Project sources

- `.planning/WORKFLOW.md`, phase `01-CONTEXT.md`, `.planning/REQUIREMENTS.md`, `.planning/STATE.md`, `.planning/PROJECT.md`, `.planning/ROADMAP.md`.
- `docs/bootstrap/architecture.md`, `docs/bootstrap/verification.md`, `.planning/research/FEATURES.md`, `.planning/research/PITFALLS.md`.
- `docs/research/upstream-2026-10-31/09-nesturbator-integration.md`, `11-owned-core-sequence.md` — prior source review/sequence, not runtime evidence.

## Metadata

**Confidence breakdown:** Standard stack MEDIUM (docs/local probe, no build); architecture MEDIUM (accepted decisions/source review, no adapter); pitfalls MEDIUM (source-defined semantics, untested); CI cost MEDIUM (published rules, account data unavailable).  
**Research date:** 2026-10-31  
**Valid until:** Recheck public release, runner labels/image and billing rules before CI activation.

## RESEARCH COMPLETE
