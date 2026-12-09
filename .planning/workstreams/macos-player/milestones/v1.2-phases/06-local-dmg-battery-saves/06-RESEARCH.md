---
phase: 06-local-dmg-battery-saves
date: 2026-11-20
status: complete
source: local codebase and accepted phase evidence
---

# Phase 6 Research: Local DMG Battery Saves

## Recommended implementation path

Reuse the public persistent-media API and the host-owned envelope pattern already documented in `docs/muhtari-save-fixture.md`. Keep the new file layer internal to the macOS player; the SDK does not provide a save-file format or durable acknowledgment.

1. Hash the exact ROM bytes while `LFHostSession` still owns `contentBytes`; bind the digest to the selected profile/configuration. Do not use a path or filename as content identity.
2. After `lf_load` succeeds, query/copy the selected media metadata and validate the save envelope, profile/configuration, content digest, media identity, exact 8,192-byte extent, and payload digest. Call `lf_import_media` only on an exact match and before the first positive `lf_advance`.
3. During the serialized stop/drain, after guest work is quiescent and before `lf_destroy`, copy the full media span through `lf_copy_media`. Stage the complete record in a temporary file in the destination directory, close it, rename it over the prior save, reopen and verify the record, and acknowledge only after exact readback.
4. Use an injected file root/commit failure seam in headless tests. A failed pre-rename write must leave the prior committed bytes and its host acknowledgment unchanged, clean the temporary file, and allow a fresh process to load the previous checkpoint.
5. Add one supervised hidden AppKit fresh-process journey on the generated DMG battery fixture: the first process reaches the independent checkpoint and closes normally; a second process imports before positive guest work and reaches the next literal checkpoint. Keep fixture/save files in ignored build output, not the user's real Application Support folder.

## Contract facts and pitfalls

- The selected `gabbaboy-dmg-v1` / `gabbaboy-dmg-default` MBC1 battery route exposes one mapper-specific `gabbaboy-dmg-mbc1-battery-v1` media span of exactly 8,192 bytes. The ROM-only route exposes no media span.
- `lf_import_media` is valid only after successful load and before the first positive advance. Session code already performs an initial positive advance immediately after loading, so restore must be inserted before that point.
- `lf_media_info.guest_generation` describes core media changes, not a host file revision or disk acknowledgment. Track durable file state in the host envelope/commit flow.
- The generated battery guest starts with erased RAM and has independent checkpoints 0, 1, and 2. The existing public-consumer checks compare the complete media span; reuse the independent oracle rather than deriving expected values from the exported bytes.
- Reject invalid lengths, trailing data, unsupported version, wrong profile/configuration/content/media identity, and payload digest mismatch before calling `lf_import_media`.
- A same-directory staged write and rename protects the prior file for the tested pre-rename failure. The existing evidence explicitly does not claim power-loss, OS-crash, post-rename, multi-writer, or generalized retry guarantees.
- Do not serialize or import A78 RAM, snapshots, CGB media, or another DMG mapper; do not add dependencies or public SDK API.

## Focused verification sequence

Use static format/size checks and headless envelope/identity/write-failure tests first. Then build the affected native targets and run only the player documentation check, affected DMG session tests, a compact A78 shutdown regression, the product fixture boundary, and the one supervised restart journey. Reuse the Phase 5 full-screen evidence; no full Phase 5 UI suite is needed for battery file cases. No hosted CI or `act` run is required for AppKit/AudioToolbox behavior on this local macOS arm64 host.

## Source references

- `docs/gabbaboy-profile.md` — exact DMG battery profile, import timing, identity, and public media ownership.
- `include/libfuturo/libfuturo.h` — caller-owned media copy/import contract.
- `docs/muhtari-save-fixture.md` — record envelope, staged rename, readback, and previous-save preservation control.
- `tests/fixtures/gabbaboy/README.md` — generated fixture digest and independent progress oracle.
- `tests/installed-consumer/gabbaboy_session.c` — public battery copy/import and mutation-control patterns.
- `src/macos-host/LFHostSession.m` and `src/macos-host/LFHostApplication.m` — serialized load/advance/stop and AppKit drain seams.

_Research artifact was completed inline from these inspected sources after bounded delegated research did not produce a file._
