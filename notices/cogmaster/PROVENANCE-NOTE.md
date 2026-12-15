<!-- SPDX-License-Identifier: Apache-2.0 -->
# LibFuturo note on the Cogmaster copyright holder line

This note is authored by LibFuturo. It sits beside the upstream `LICENSE` and
`THIRD-PARTY-NOTICES.md`, which are stored byte-for-byte as Cogmaster v0.22.0
shipped them. Nothing here edits, replaces or qualifies those texts.

Read on 2026-12-15, read-only, at upstream commit
`7a5bb696a76ed99ac884d094f76f92f6e4f2cd96` (tag `v0.22.0`).

## What the upstream holder line says

Cogmaster's `LICENSE` is the MIT license. Its line 3 is:

> Copyright (c) 2026 muhtari contributors

The same line appears in the `LICENSE` of the Muhtari source LibFuturo already
fetches for its own builds (`Copyright (c) 2026 muhtari contributors`, line 3),
so the two repositories name the same holder.

## What the upstream provenance file says

Source: <https://github.com/szTheory/cogmaster/blob/7a5bb696a76ed99ac884d094f76f92f6e4f2cd96/PROVENANCE.md>
(quoting only the relevant lines; the file is not copied here).

- Line 52, source table row: `muhtari 952fce970117 [PV.06] | MIT; same owner |
  All of it, except its third-party files (libretro.h, the a7800 palette) and
  7800 facts`.
- Line 78: the runner, libretro adapter, state visitor, CRC/SHA/PNG helpers,
  tests scaffolding, CI, hygiene, repo settings and publish files are seeded
  from `muhtari @952fce970117`, license `MIT, same owner`.
- Lines 92-93: code taken from muhtari or nesturbator carries no header; the
  commit body says `Seeded from muhtari <sha> <path> (same author, MIT).`
- Line 104: each release library zip holds `LICENSE` and `THIRD-PARTY-NOTICES.md`
  at its root, so the notices travel with the library.

## Conclusion

The `muhtari contributors` holder line is consistent with a same-owner
carry-over of seeded Muhtari scaffolding into a repository whose own files are
covered by that same `LICENSE`. Nothing in the upstream provenance file
contradicts the MIT grant, and the release archive carries the license text
unchanged. LibFuturo ships the upstream `LICENSE` exactly as published.

## Assumption A1 (unconfirmed)

Assumption A1: the holder line is an unintentional carry-over from seeded
Muhtari files and not a separate rights holder. The evidence above is consistent
with A1 but does not prove it. Only the repository owner can confirm the
intent, or decide to correct the holder line upstream. LibFuturo cannot and does
not edit upstream; the owner has not confirmed A1 as of the date above.
