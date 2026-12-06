---
phase: 08-ubuntu-window-picker-audio-feasibility
verified: 2026-12-06
status: passed
score: 4/4 roadmap criteria verified
---

# Phase 8 Verification

| Roadmap criterion | Verified result |
| --- | --- |
| Ubuntu software window, resize, and fullscreen | The original Ubuntu 24.04 x86_64 GDM X11 console presented changing frames, confirmed the resize, and entered and left fullscreen. |
| Real picker and responsive event loop | Cancel, retry, accept, and quit passed. The callback-owned path remained valid and frames progressed during the picker journey. |
| Audio formats and device failure | A78 mono and DMG stereo both passed with interleaved S16 at 48 kHz. The probe observed logical device loss, refused the removed physical device, and restored the baseline audio route. |
| Backend selection | The final evidence validator selected SDL 3.4.20, with console restoration verified and no blocker. |

[Combined native result](evidence/desktop-feasibility-private-ssh-14-managed-quit.json) · [Artifact provenance](evidence/phase8-native-quit-bundle-build.json)

The native validator and offline preflight passed on 2026-12-06. The reviewed AWS operations verified removal of the temporary SSH, reboot, and policy-readback grants. The journaled S3 transport was removed, and the final readback verified the expected stack template and surviving policies. [Grant cleanup verification](08-14-GRANT-CLEANUP-REVIEW.md)

The phase qualified backend behavior on the managed Ubuntu fixture. Physical audibility, the integrated player, the installed product, and hosted acceptance remain outside this evidence.
