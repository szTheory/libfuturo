---
status: passed
phase: quick-261115-uvx
plan: "01"
verified: 2026-11-15
---

# Quick 261115-uvx Verification

The product player now has a first-level **LibFuturo** application menu with **Quit LibFuturo** bound to `NSApp terminate:` and Command-Q. File > Open remains available. The installed-host test configuration checks the title, action, target, key equivalent, and Command modifier.

## Results

- `./scripts/check-macos-player.sh --build` — passed. Product-only and installed-consumer builds passed, bundle checks passed, and the local development app in the user's Applications folder was updated.
- `./scripts/check-macos-player.sh --tests '^native_open_retry$'` — passed, 1/1. This exercises the test-mode application-menu assertion.
- `./scripts/check-macos-player.sh --docs` — passed.
- `bash -n scripts/check-macos-player.sh scripts/install-macos-player-local.sh` — passed.
- `git diff --check` — passed for the scoped change.

The restricted workspace run could not access `~/Applications` for installation and could not launch the focused test through LaunchServices. The same bounded build and focused test passed with host access; these sandbox failures did not indicate a product failure.

No user-dependent verification is required. This confirms the menu contract and local build; it does not claim public signing, notarization, or release qualification.
