# Feature Research

**Domain:** One released NES profile through an installed console-core SDK and native host
**Researched:** 2026-11-03
**Confidence:** MEDIUM

## Feature Landscape

### Table Stakes

| Feature | Why Expected | Complexity | Notes |
|---------|--------------|------------|-------|
| Complete release entry receipt | The adopter needs to know exactly which package, profile and content rights are being qualified. | HIGH | Require immutable package/source/build identities, profile metadata, scenario digest and use/notice terms, plus the specified upstream CI evidence before version-specific work. |
| Public installed-consumer route | A release integration claim must work with what an adopter installs. | HIGH | Relocate the installed package and consumer; prove execution cannot resolve files from the checkout, build tree or staging directory. |
| Independent gameplay oracle | A running core or upstream runner alone does not establish correct observable play through libfuturo. | HIGH | Check a defined input sequence against expected progress/output using an oracle independent of the scenario runner. |
| Truthful profile-driven host | Timing, format and input handling must match the released profile. | HIGH | Use only receipt-declared fields. If cadence is absent, constrain the claim to manually stepped gameplay. |
| Identity-bound evidence and negative controls | A green result must correspond to the selected release and intended scenario. | HIGH | Bind receipt, fixture/license, installation, binaries and reports; reject wrong identity, oracle result, metadata/capacity, missing proof and failed cleanup. |
| Ordered cleanup | The core, host and process must finish in a defined order after both normal play and errors. | MEDIUM | Reuse v1.2 lifecycle patterns where they fit the Nesturbator profile; confirm exit and teardown facts in the evidence. |

### Differentiators

| Feature | Value Proposition | Complexity | Notes |
|---------|-------------------|------------|-------|
| Independent scenario result at the host boundary | Proves more than package loading or frame production: LibFuturo input leads to a known gameplay change. | HIGH | The released scenario needs a specific state/output oracle and may require an initial state or settling sequence supplied by its receipt. |
| Relocation and identity failure controls in the same acceptance route | Makes the proof reproducible by an adopter and difficult to satisfy with stale or substituted artifacts. | HIGH | Existing installed-consumer tests provide useful patterns, but a new release route needs its own identities and result fields. |

### Anti-Features

| Feature | Why Requested | Why Problematic | Alternative |
|---------|---------------|-----------------|-------------|
| General NES/game compatibility claim | One game can make a demo feel complete. | One licensed scenario and one profile cannot establish broad compatibility or hardware accuracy. | State the exact release/profile/scenario and target in every claim. |
| Real-time pacing when profile cadence is missing | “NTSC” sounds like a scheduling promise. | A timing-family label is not a declared rational cadence or wall-clock guarantee. | Manually step the scenario or leave pacing unresolved. |
| Playstead adoption bundled with this host | Playstead is an intended product consumer. | A LibFuturo-owned app does not prove the separate Playstead integration boundary. | Keep Playstead adoption as a later independent outcome. |
| Snapshots, browser, multiple cores or broad platform coverage | These are valuable future directions. | They expand the acceptance boundary and test unrelated semantics. | Keep them as separate roadmap outcomes. |

## Feature Dependencies

```text
Nesturbator receipt + exact upstream gate
    └──> choose exact package/profile/scenario
            └──> build relocated installed consumer
                    └──> run host input/gameplay scenario
                            └──> independent oracle + identity-bound report
```

### Dependency Notes

- **The consumer proof requires the accepted receipt:** without the package/profile/scenario identity and required upstream CI evidence, there is no version-specific dependency to pin or qualify.
- **The oracle requires licensed scenario details:** fixture identity, permission/notice terms, expected input and expected result must be available before the consumer can make a lawful, repeatable claim.
- **Pacing requires profile cadence:** if the release omits cadence, keep the scenario manually stepped rather than borrowing an assumption from the existing adapter or another core.

## MVP Definition

### Launch With (v1.3)

- [ ] One receipt-gated released Nesturbator package/profile/scenario — the claim must be attributable to exact artifacts and permitted content.
- [ ] One relocated installed consumer and LibFuturo-owned host — proves the public consumer boundary.
- [ ] One independent gameplay oracle and identity-bound evidence path with calibrated failure controls — proves the observed route rather than only successful startup.

### Defer

- [ ] Playstead, browser, additional platforms and profiles — each needs its own consumer and qualification evidence.
- [ ] Machine snapshots, hardware accuracy, broad game compatibility and software release — separate semantics or authority.

## Sources

- [Nesturbator v0.1.12 release](https://github.com/szTheory/nesturbator/releases/tag/v0.1.12) and [official release API](https://api.github.com/repos/szTheory/nesturbator/releases/latest) — published artifact identity baseline.
- Accepted milestone direction and hard gate, now recorded in `.planning/PROJECT.md` and `.planning/PRODUCT-ROADMAP.md`.
- `docs/nesturbator-profile.md` and `tests/installed-consumer/nesturbator_session.c` — current diagnostic fixture and oracle patterns.
- `tests/installed-consumer/relocate-consumer.sh` — current installed-consumer isolation pattern.

---
*Feature research for: v1.3 NES Through LibFuturo*
*Researched: 2026-11-03*
