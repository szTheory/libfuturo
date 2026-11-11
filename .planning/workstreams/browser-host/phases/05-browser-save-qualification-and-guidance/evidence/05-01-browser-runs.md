# Plan 05-01 Browser Run Record

All browser reports remain in ignored `build/browser-host-worktree/` output. Each listed report is retained; failed attempts are diagnostic history, not evidence for acceptance.

## Accepted Run

- Run: `host-saves-20261111T053846Z-67994`
- Report: `build/browser-host-worktree/host-saves-20261111T053846Z-67994/browser-report.json`
- Result: `browser-pass`
- LibFuturo source commit/tree: `eac2693bc30cb164e766874e98d6e29780427cef` / `0b0a391a1c25113b4363f3400631669509fcbac9`
- Relocated package build ID: `sha256:e0abfa1cb1bcb1277baca3a5faef97023c5a24882f266531f0ec825a88804860`
- Package archive SHA-256: `afab6f371f1c1bf267814e051a77d61b5cceddba19c782cde19fceaaef7ce7cd`
- Core: Muhtari `0.11.1`, pinned source revision `d58f125297c4d63a7a8108112a5eafff6f53a76a`
- Save diagnostic: `tests/diag/battery.a78`, manifest `tests/roms/manifest.txt`, fixture source commit `4642ded6d026f456acf798a43efb081b76987018`, MIT, 16,512 bytes, SHA-256 `10f5bc279d8147b3348e102ca9f7e4dc496dd31b5099adb2ef64320e987fb4d4`
- Browser: Chrome for Testing headless shell `157.0.8103.50`, archive SHA-256 `7bf0d41e424efd1d6281c4162993ab9dc5de92fac213c211614905a71c057d0f`
- Assertions: 1/1 save committed with exact fresh readback at revision 1; same target and origin reloaded into a new JavaScript realm; reselected fixture restored the full-span 1/1 media oracle at progress 0 before any guest advance; the continuation reached 2/2 and committed/read back revision 2. Console, network, and CDP protocol error lists were empty.

## Preserved Failed Attempts

| Run | Source snapshot commit | Observed failure | Diagnosis/follow-up |
|---|---|---|---|
| `host-saves-20261111T035719Z-33334` | `0550cd6dd24774787d56efc11160c0e0de3a05ba` | Native battery transaction/readback timed out. | Early counter fixture and save-flow diagnostics; superseded by exact source-bound oracle. |
| `host-saves-20261111T040317Z-77331` | `35837bdba655bfbf61e80e4f4b57f59a794ff6ad` | Native battery transaction/readback timed out at progress 2. | Early counter fixture did not establish the pinned diagnostic media oracle. |
| `host-saves-20261111T040932Z-39734` | `2bd86e812d97dafba700048d6c566dfb6909c7a9` | Generated-fixture counter-2 oracle timed out. | Incorrectly treated the project's generated input/audio ROM as the battery diagnostic. |
| `host-saves-20261111T041501Z-63080` | `ef8c75af5ae140cbcc96836273a17b1e61da86a7` | Counter-1/2 media oracle did not match after 5,374 advances. | Same fixture identity mistake; no media generation change. |
| `host-saves-20261111T050303Z-54146` | `aeab16a3ca8b083d2d1a914dbaa0ddf6795d5cb6` | Exact battery-fixture 1/1 wait timed out at progress 0 after one failed advance. | Generated-ROM PCM check was still applied to the pinned battery diagnostic. |
| `host-saves-20261111T050957Z-96502` | `b093da98fe2cc5d63aee4e56de9a9c9c51e985d5` | Exact battery-fixture 1/1 wait timed out at progress 0; `start-failed`, audio oracle invalid. | Exact fixture discriminator was added to preserve strict generated-fixture PCM checks and use generic bounded PCM validation for the battery diagnostic. |
| `host-saves-20261111T051923Z-31240` | `a35c87b9446d90cfe299d9996c66a2f5824d70cc` | Reload poll raised `Module._lfweb_profile_query_count is not a function`. | Poll evaluated host state before the fresh page's explicit Module-ready signal; host report is now gated on `data-ready`. |
| `host-saves-20261111T052438Z-61900` | `499862e4965858a0ece7a186a10297a76aa7127a` | Reload and initial save succeeded; reselected-fixture restore timed out. | Led to restore-order diagnostics. |
| `host-saves-20261111T052817Z-77617` | `2f9d14b38011ca64053dd1c695feb8291381688a` | Stored row existed but restore status was `refused`, with zero progress. | Import ran before current media identity/extent were seeded; `_lfweb_copy_media()` now seeds them before validated row import. |
| `host-saves-20261111T053304Z-70675` | `b0cee215e25e92db483641f749a40cf8e42a7dad` | 1/1 save and restore-before-advance succeeded; 2/2 continuation did not start. | At timeout `start_attempts=0`; route now checks enabled/visible control state, scrolls to Start before the trusted click, and waits briefly for handler entry before the bounded oracle wait. |

These reports and their logs were left in place. No payload bytes or selected-session digest were copied into this record.
