# Core pins: Cogmaster and Genewhip

LibFuturo pins Cogmaster and Genewhip by exact identity. Phase 24 consumes the
Cogmaster pin for the enabled SMS II profile; Phase 26 consumes the Genewhip
pin for Genesis. Both acquisition routes verify the release bytes and fail
closed on a mismatch.

Pin values live in `cmake/CorePins.cmake` (data only). When a profile is enabled,
its pin, installed archive, source receipt or publisher qualification, and
notices contribute to the LibFuturo build identity because they determine the
shipped package.

| Core | Tag | Source commit | Archive | Archive sha256 |
|------|-----|---------------|---------|----------------|
| Cogmaster | `v0.31.0` (not a pre-release) | `4c744bd956cce682c0b96d853e50c04f3868eec6` | `cogmaster-library-macos-arm64.zip`, 148558 bytes | `e9436231adbc9e03a2e1b26e44e012fc4686e566b001227d7514c0658074afcc` |
| Genewhip | `v0.6.0` (pre-release) | `c21102c7f8283e53cc4b035b0763aaeb9fcbfb8e` | `genewhip-0.6.0-sdk-diagnostic-darwin-arm64.tar.gz`, 166406 bytes | `af19c54cb941db0f5aceba4b1793c45a59853e2f2f1ed10edb3991e2e5f60ea5` |

Cogmaster observed version tuple (runtime probe): library 0.31.0, api 19, abi 1,
behaviour 22, state 19. Genewhip API version: 7 (`GW_API_VERSION`, and
`api_version` in the archive metadata). Genewhip ships its own qualification
asset, pinned by digest, so LibFuturo authors no receipt for it.

## Every core in 0.4.0

| Core | Version | Source commit | Archive or tarball SHA-256 | Status |
|---|---|---|---|---|
| Cogmaster | `v0.31.0` | `4c744bd956cce682c0b96d853e50c04f3868eec6` | `e9436231adbc9e03a2e1b26e44e012fc4686e566b001227d7514c0658074afcc` | Current |
| Genewhip | `v0.6.0` (pre-release) | `c21102c7f8283e53cc4b035b0763aaeb9fcbfb8e` | `af19c54cb941db0f5aceba4b1793c45a59853e2f2f1ed10edb3991e2e5f60ea5` | Current |
| GabbaBoy | `v0.5.0` | `c2a32389046334deaa2b3004b0bf1e2268777510` | `6a66861e0acb5f06f27930922da12b23a36853ee5f0ed1643921507e88794fc8` | Current |
| Muhtari, API 8 | `v0.18.1` | `a051a3b3e3da1464c92d1e8084465411cb1f228d` | `2a33e06aacfc592ca481a32863ee105b2c044cd18ea51b5e55af7a4b8aa13079` | Current |
| Muhtari, API 7 | `v0.10.0` | `d5fd241e3f4d701d73867cc2e465c56a6fe6793d` | `379f5948cd2029ed489fdd075d84b7675df61d2bf69c102e6c4bea722247d812` | Held: no newer release offers API 7 |
| Nesturbator, experimental package | `v0.1.35` | `4053e59bc654997383844dc7b9de39436123d7bb` | `281728b16b7cc541bf022307d580cb4629491502c3017e0d8c785ba4bb9fb0e2` | Current |
| Nesturbator, source route | `v0.1.12` | `2338608ab184f040620a30d17756f5e06a42d4e3` | `1f91c2f0d65ef9f30ebef0bea4669035dc7e9908678f4c6e7a5ae2866b79a70d` | Held: the qualified battery snapshot route is tied to this build |
| twentysixhundo | `v0.8.0-preview.1` | `e7e0a34e666864ff7b904fda1752562ba1dacd98` | `8c079be0396262e68b35923670d83af060a110e4b0032fc7810bbdd46fce3468` | Unchanged in 0.4.0 |
| ColecoLoco | `v0.6.0-preview.1` | `4b836b4029601d013a03caefb1a65b8e88407781` | `0af008ab26e773f028960791887dadee66127df1af2cfabe912231f33a567101` | Unchanged in 0.4.0 |

The SHA-256 is of the pinned release archive for Cogmaster, Genewhip and the
Nesturbator package, and of the source tarball for the others. GitHub does not
promise stable bytes for generated source tarballs.

The two held source-route tarball digests were read on 2026-12-17.

## What "archive digest" means

LibFuturo pins the macOS arm64 release archive each adapter will link, because
those are the bytes the adapters consume. The release `SHA256SUMS` digest is
recorded too. GitHub's generated source tarball is not stable-digested upstream
and is not needed: the commit pins source.

The enabled Cogmaster package pins the extracted static library separately from
the ZIP container: `lib/libcogmaster.a` has SHA-256
`f79dbe9df15b0e9dc6366f4297177e2e46a435379185da39d9e9a2aefad76822`.

The enabled Genewhip package likewise pins its extracted `libgenewhip_core.a`
(`7bc02de4fe7a288a57b49ab75b0be5d8a52e2b8cc805c31de4d9f948c568a0f0`) and
preserves the publisher's qualification JSON byte-for-byte
(`55f9e2a567bfd9c67bbee43b765140c6f6ded5af28f73c0c4a0dc1a84267e00e`). That
receipt describes a local, clean-source SDK qualification for the pinned
runtime content identity
`cb612ebc860607485a84dfe125fddbfdcfbb02704b8cd5513a257d183246b10a`; it is
not a hosted CI attestation, signature or notarization. The archive is a
diagnostic release and the SDK install intentionally ships only the library,
qualification bytes and required notices, not upstream diagnostic programs or
ROM content.

## Bump record, 2026-12-17

Genewhip moved from `v0.4.0` to `v0.6.0`. Both releases are published,
non-draft pre-releases, checked with `scripts/verify-core-pins-online.sh`
(`draft=false prerelease=true`, result `pass`). Upstream 0.6.0 reworks 68000
timing, but every recorded Genewhip oracle value is unchanged: the direct-core
reference and the public consumers pass against the values measured on 0.4.0.
API 7 adds typed load reasons and refuses cartridges that declare only an
unsupported region; the adapter reports that case as `LF_UNSUPPORTED`. Battery
saves written by the old pin load with the new one. This is a local windowless
result, not a hosted qualification.

Cogmaster moved from `v0.22.0` to `v0.31.0` (published, non-draft, not a
pre-release). No SMS or Game Gear video, PCM or input oracle value changed, and
battery saves written by the old pin load with the new one. API 19 adds two
cheat status codes; the adapter maps them and LibFuturo exposes no cheat
function. Upstream corrected the holder name in its `LICENSE`, so the
LibFuturo note about the earlier holder line is removed. This is a local
windowless result, not a hosted qualification.

GabbaBoy moved from `v0.3.0` to `v0.5.0` for the macOS and Linux players and the
SDK. The public header is unchanged. Save states are now format 2, behaviour 2,
so snapshots from the old pin are refused; battery saves written by the old pin
load with the new one. The fixture ROMs' video, PCM and battery oracle values are
unchanged; only the snapshot sizes (taken from the core) moved. Upstream states
that 0.5.0 reworks DMG pixel transfer and records no passing external DMG timing
run. Linux was not built or run here: its pin literals are updated, and the
Linux player is unqualified on the new pin until hosted CI passes.

## Source pins

GabbaBoy and Muhtari are built from source. The full commit is the pin. The
SHA-256 is of the source tarball downloaded from GitHub's `tarball/<commit>`
endpoint on 2026-12-17; GitHub does not promise those bytes are stable, so the
build does not check it. Release state was read with `gh release view`
(published, not a draft).

| Core | Route | Tag | Source commit | Tarball sha256 |
|------|-------|-----|---------------|----------------|
| GabbaBoy | macOS and Linux players, SDK | `v0.5.0` | `c2a32389046334deaa2b3004b0bf1e2268777510` | `6a66861e0acb5f06f27930922da12b23a36853ee5f0ed1643921507e88794fc8` |
| Muhtari | API 8: browser package and PAL app | `v0.18.1` | `a051a3b3e3da1464c92d1e8084465411cb1f228d` | `2a33e06aacfc592ca481a32863ee105b2c044cd18ea51b5e55af7a4b8aa13079` |
| Muhtari (held) | API 7: default macOS player | `v0.10.0` | `d5fd241e3f4d701d73867cc2e465c56a6fe6793d` | `379f5948cd2029ed489fdd075d84b7675df61d2bf69c102e6c4bea722247d812` |

Muhtari API 7 is held at `v0.10.0` because no newer release offers API 7. The
API 8 route moved from `v0.12.0`: behaviour revision 6 to 8 and reported state
format 1 to 3. The state format is per machine; the snapshot header records the
format of the captured state, which is 1 for the qualified fixture. Frame, PCM
and palette oracles are unchanged. `host/palette.c` is byte-identical. Upstream
added an Emscripten section to `THIRD-PARTY-NOTICES.md` for its own release
bundle; LibFuturo builds Muhtari from source and does not ship that bundle.
Browser battery rows saved by the previous build are refused and left in place.

The browser player alone (`LIBFUTURO_WEB_PLAYER_CORE=ON`) pins Muhtari 0.18.2 at
`9a16023de2c5445653d877c4af3ca4ed051c451b`.

## The Cogmaster receipt

`docs/receipts/cogmaster-v0.31.0.json` is authored by LibFuturo; the publisher
ships none. It records tag, commit, archive name, size and sha256, the
`SHA256SUMS` digest, the observed version tuple, the observation method and
date, and the notice digests. It binds source identity, archive identity and the
observed tuple only. It proves nothing about gameplay, accuracy, performance,
saves, snapshots or any ROM. The behaviour revision is not a header macro, which
is why the tuple comes from `scripts/cogmaster-version-probe.c` and not a header
grep.

## What is checked, and the limit

The offline core identity tests run in `./scripts/check.sh`:

- `core_pins`: formats of every pinned value, the receipt against the pins, and
  the shipped notice digests.
- `core_pins_controls`: thirteen negative controls (wrong tag, commit and
  archive digest per core; malformed observed and pinned values; three receipt
  mutations), each with its own failure message.
- `core_notices`: a staged install of the `lf_core_notices` component into a
  scratch prefix, five files, pinned digests, license anchors, two controls.
- `cogmaster_sms_source`, `cogmaster_sms_reference`,
  `cogmaster_sms_oracle_controls`, and `cogmaster_sms_relocated`: the generated
  SMS fixture, independent upstream observations, three oracle mutations, and
  the same public suite through the moved installed package.
- `genewhip_source`, `genewhip_reference`, `genewhip_output_faults`, and
  `genewhip_relocated`: generated two-port Genesis playback and independent
  direct-core observations, source-only output-loss controls, and the same
  public suite through the moved installed package with active path denial.

These prove internal consistency and rejection of wrong values. They do not
prove upstream bytes. Only `scripts/verify-core-pins-online.sh` (manual, needs
network and `gh`, never run by `check.sh` or CI) and the Phase 24 and 26
acquisition steps do. A scheduled pin-drift canary is deferred.

## Bumping a pin

1. Derive the new tag, commit and archive digest from GitHub and the downloaded archive.
2. Update `cmake/CorePins.cmake`, the receipt and the notice digests together.
3. Re-copy upstream notice files byte-for-byte and update the digests; update the
   probe tuple and observation date in the receipt.
4. Run `scripts/verify-core-pins-online.sh` and record its output.

## Notices

`notices/cogmaster/` and `notices/genewhip/` hold the upstream MIT, emu2413 MIT
and ymfm BSD-3-Clause texts byte-for-byte. They install to
`share/licenses/<core>` through the `lf_core_notices` component, which remains
available for its independent notice check. An enabled Cogmaster install also
includes its two notices in the ordinary default install beside the colocated
archive and receipt. An enabled Genewhip install carries its three notices,
library and publisher qualification through the ordinary SDK install.
Disabled packages expose neither optional core's target, identity metadata nor
artifacts.

## Nesturbator, 2026-12-17

The experimental NES release-package route moved from `v0.1.20` to `v0.1.35`
(`4053e59bc654997383844dc7b9de39436123d7bb`, published, not a draft). The pinned
archive is `nesturbator-0.1.35-library-macos-arm64.zip`, 147087 bytes, SHA-256
`281728b16b7cc541bf022307d580cb4629491502c3017e0d8c785ba4bb9fb0e2`, with
receipt `provider-ntsc-release.json`, SHA-256
`901c2bfe742436f3657ae2404e509937933b0677449d2ba1f6ec09b6eb730e3b`. It
declares ABI 1, behaviour 26 and state format 13. No frame, PCM, video size,
rate or sample-count oracle value changed: direct calls into the packaged
library give the same generated-cartridge colours and silence, and meet the
upstream DABG scenario's state, input-response and non-silent PCM predicates.
The new `nesturbator_load_cartridge_board` call is not exposed. The packaged
gameplay guide still describes behaviour 23 and state format 11; the machine
profile, header and receipt agree on 26 and 13.

Upstream rewrote the history of its main branch on 2026-12-17, and `v0.1.35` is
the first release built from the new history, so LibFuturo takes it in place of
an earlier release. Upstream states that `src/` is unchanged from the last
release before the rewrite and that the public header differs in the version
string.

The Nesturbator source pin stays at `v0.1.12`
(`2338608ab184f040620a30d17756f5e06a42d4e3`) because the qualified battery
snapshot route is tied to that build. That commit is not on upstream main after
the rewrite, so upstream must keep the `v0.1.12` tag: every published LibFuturo
build fetches it. The opt-in NES route of LibFuturo `v0.1.0` to `v0.3.0` also
needs the `v0.1.20` release assets.
