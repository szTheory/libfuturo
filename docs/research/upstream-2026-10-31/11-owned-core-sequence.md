# Initial sequence: synthetic conformance core and owned real cores

Updated 2026-10-31 after the maintainer accepted the native headless integration outcome and identified nesturbator and muhtari as mature owned-core candidates. The first milestone must still prove a real core through the public consumer boundary, including game progress across restart. This note records that scope direction and a recommended sequence; it does not implement an adapter or replace GSD requirements/roadmap approval.

## Recommendation

Use **a synthetic conformance core first for development and deterministic CI**, then **nesturbator as the preferred first real-core integration**. Keep **muhtari as the leading second owned-core comparison**. SameBoy remains a publicly researched fallback or later independently authored comparison; it is not another required first-milestone integration.

The synthetic core produces small prescribed outputs, logical-input reactions, guest progress and save bytes. It can deliberately exercise short buffers, unsupported capabilities, early stops, malformed inputs, output pressure, allocation/storage failures and cleanup. Keep it test/example code, with simple independently stated expected results and bounded fault scenarios. It has no obligation to emulate NES or Atari hardware. It is useful throughout development and cannot satisfy the real-core acceptance gate.

Begin integrating the real core early through a **libfuturo-owned adapter around its existing public C library**, rather than waiting for either upstream project to implement libfuturo exports. This avoids a dependency on simultaneous releases. The user can coordinate upstream improvements when an actual gap appears. Preserve one canonical machine implementation and existing libretro routes.

## Why nesturbator first

The read-only review found an opaque C instance, cartridge loading, two-port logical input, bounded frame execution, caller-owned video/audio, guest ticks, a battery RAM span/generation, and an installed static CMake/pkg-config route. Its snapshot API also has validation-before-apply semantics in inspected source. That supports the proposed narrow adapter without a new upstream interface. [Nesturbator review and file/line evidence](09-nesturbator-integration.md).

Use a **frame-granular NES profile**, with instruction-quantum overshoot and actual reported progress documented. Do not pretend the public API supports arbitrary-cycle yields or sub-frame input updates. Native palette/emphasis output needs a defined host conversion. Battery import/export uses a writable span: the adapter must validate identity and exact size before copying, obey pointer invalidation, and distinguish host restoration from guest generation changes. Strong snapshot identity may need a libfuturo envelope beyond the core's CRC-based matching rules. Snapshots remain optional first-milestone scope.

The installed packaging and existing tests are source observations, not a freshly validated released artifact. Before accepting the integration, select a public source commit or package, disable unrelated upstream test/campaign targets, build/stage the library, and exercise a clean installed libfuturo consumer with an owned generated save-capable cartridge. Do not depend on private sibling checkout paths or unreleased local changes. If a suitable publicly reproducible pin is unavailable, reevaluate the candidate using muhtari or SameBoy rather than silently making CI depend on a maintainer's machine.

## Why muhtari remains valuable

Muhtari provides a separate Atari 7800 machine, more varied controller/peripheral topology, palette-indexed output, region-dependent rates and explicit HSC/EEPROM battery metadata. Its checked-in owned battery diagnostic is a concrete candidate for a two-process progress proof. The review found no public machine snapshot API: RAM export cannot substitute for CPU/device continuation state. [Muhtari review and source evidence](10-muhtari-integration.md).

This makes muhtari useful for challenging a frame-oriented contract's assumptions about save topology, device input and rates while sharing the same host/conformance path. It does not qualify every controller, target, game or timing model. If snapshots become mandatory immediately, nesturbator is the stronger current source-level fit. If a pinned muhtari artifact and battery fixture are easier to reproduce, muhtari can take the first real-core role without changing the acceptance outcome.

Both projects are owned C cores with related integration conventions. Their flexibility accelerates negotiation but can hide undocumented shared assumptions. Keep the specification authoritative, use only installed public APIs, and retain an independent-consumer or independently authored-core comparison before broad stability/adoption promises. Neither NES plus Atari 7800 nor the earlier handheld shortlist proves disc/GPU/later-generation support.

## Acceptance and CI sequence

1. Develop the minimum native contract and an installed headless consumer against the synthetic conformance core. Include expected-valid behavior and deliberate violations that show the conformance runner detects the faults it claims to catch.
2. Start the thin nesturbator adapter while the contract is still experimental. Reuse host-side lifecycle/input/output/save obligations; add only real-machine observations that have independent expected outcomes.
3. Gate milestone completion on the selected real core: load a lawful generated cartridge, apply logical inputs, execute the declared work unit, consume described A/V, save game-written persistent bytes, exit, reopen a fresh process, restore those bytes and observe the expected continued game progress. Include a failed host write that preserves the previous committed save and an invalid request with defined effects.
4. Keep synthetic fault coverage after the real path passes. Synthetic results establish their covered contract behavior; real-core results establish the named adapter/core/consumer profile; neither establishes general hardware accuracy or real-device qualification.

If upstream work slips, independent synthetic/host/contract work can continue, but the real-core gate stays pending. Do not relabel the synthetic implementation as sufficient proof to close the milestone.

## Coordination and authority

| Owner | Initial responsibility | Negotiate only when evidence requires it |
|---|---|---|
| libfuturo | Contract, SDK, synthetic core, host, conformance, thin adapter and reproducible consumer proof | A missing operation, timing guarantee, save import rule or version mismatch that cannot be adapted honestly |
| nesturbator | Its canonical NES machine, public library/API/package and existing libretro behavior | Smaller guest-work units, stronger identity or an actual public API gap; no speculative rewrite |
| muhtari | Its canonical Atari machine, public library/save metadata and existing host routes | Optional snapshot support or a concrete device/save integration gap; no fake snapshot capability |
| Maintainer | Product priorities and any separately authorized work in the core repositories | Real scope, deployment/trust and cross-project changes |

Read-only inspection did not authorize source changes, CI/campaign reruns, hardware testing or workflow advancement in either sibling. Nesturbator's existing CI/campaign stop and muhtari's blocked host-flow evidence remain intact. A future libfuturo-owned narrowly scoped consumer check must not invoke stopped upstream gates indirectly.

The maintainer reports successful RetroArch use and substantial nesturbator gameplay on Steam Deck through ES-DE. Retain that as user-reported host-route evidence; it was not independently reproduced here and does not qualify a future libfuturo adapter. No build, core run, installed-package check, ROM inspection or device test was performed in this review.

## Accepted deployment decision and current GSD state

The maintainer accepted the recommended **selected trusted source/static integration** for milestone one after the consequence was explained: a faulty in-process native core can crash or corrupt its host. Independently installable native plugins, stable plugin ABI/loading and crash isolation remain deferred. This resolves the deployment fork; do not ask for another acknowledgment of the same choice.

The accepted project direction is the native headless integration outcome, synthetic conformance core for development/CI, nesturbator as the preferred first real proof, game saves across process restart, and muhtari as the leading later comparison. Public pins, actual API details, adapter correctness, snapshot feasibility and qualification remain downstream evidence work. The maintainer approved PROJECT.md creation; [PROJECT.md](../../../.planning/PROJECT.md) now captures current context and [PRODUCT-ROADMAP.md](../../../.planning/PRODUCT-ROADMAP.md) preserves the rolling horizons. Workflow configuration and requirements/active-roadmap scoping are still pending; do not repeat the completed PROJECT.md creation gate.
