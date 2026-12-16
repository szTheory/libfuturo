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
| Cogmaster | `v0.22.0` (not a pre-release) | `7a5bb696a76ed99ac884d094f76f92f6e4f2cd96` | `cogmaster-library-macos-arm64.zip`, 146692 bytes | `4ece1fe0075836b71c959ab405a2037282e7d086c47df2630db0ffbfca876b0c` |
| Genewhip | `v0.4.0` (pre-release) | `089ee7caddb5231df26bae07ba3a0513c9785652` | `genewhip-0.4.0-sdk-diagnostic-darwin-arm64.tar.gz`, 148471 bytes | `0c82b6fcff7bf2320913b1d9c0af2586775f841a05efa4d82c2eb8d1a7610b9f` |

Cogmaster observed version tuple (runtime probe): library 0.22.0, api 16, abi 1,
behaviour 22, state 19. Genewhip API version: 6 (`GW_API_VERSION`, and
`api_version` in the archive metadata). Genewhip ships its own qualification
asset, pinned by digest, so LibFuturo authors no receipt for it.

## What "archive digest" means

LibFuturo pins the macOS arm64 release archive each adapter will link, because
those are the bytes the adapters consume. The release `SHA256SUMS` digest is
recorded too. GitHub's generated source tarball is not stable-digested upstream
and is not needed: the commit pins source.

The enabled Cogmaster package pins the extracted static library separately from
the ZIP container: `lib/libcogmaster.a` has SHA-256
`85923f8659e761db8bc2d42d96ead5a3373eddd00c566cab005c3a27ef96c16d`.

The enabled Genewhip package likewise pins its extracted `libgenewhip_core.a`
(`256bf043641195600c174f9f0f1e4792a7170e67d4c8c345544e6af7db6d4dbf`) and
preserves the publisher's qualification JSON byte-for-byte
(`312ac6a5f8e2d86ea9b65242a9a923d79278211827a6ded655da07c250bbfde4`). That
receipt describes a local, clean-source SDK qualification for the pinned
runtime content identity
`ee27b28ad13665de641eb30cb51c55072358e1bea7c20e06be279a675f78bbd5`; it is
not a hosted CI attestation, signature or notarization. The archive is a
diagnostic release and the SDK install intentionally ships only the library,
qualification bytes and required notices, not upstream diagnostic programs or
ROM content.

## The Cogmaster receipt

`docs/receipts/cogmaster-v0.22.0.json` is authored by LibFuturo; the publisher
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
  scratch prefix, six files, pinned digests, license anchors, two controls.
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
and ymfm BSD-3-Clause texts byte-for-byte, plus the LibFuturo-authored
`notices/cogmaster/PROVENANCE-NOTE.md`. They install to
`share/licenses/<core>` through the `lf_core_notices` component, which remains
available for its independent notice check. An enabled Cogmaster install also
includes its three notices in the ordinary default install beside the colocated
archive and receipt. An enabled Genewhip install carries its three notices,
library and publisher qualification through the ordinary SDK install.
Disabled packages expose neither optional core's target, identity metadata nor
artifacts.

## Assumption A1 (unconfirmed)

Cogmaster's `LICENSE` names `muhtari contributors` as holder. Upstream's
`PROVENANCE.md` attributes the scaffolding to muhtari as `MIT, same owner`. That
is consistent with an unintentional same-owner carry-over, not a separate rights
holder (Assumption A1), but only the repository owner can confirm it. Follow-up
for the maintainer: decide whether to correct the holder line upstream.
LibFuturo cannot and does not edit upstream. See
`notices/cogmaster/PROVENANCE-NOTE.md`.
