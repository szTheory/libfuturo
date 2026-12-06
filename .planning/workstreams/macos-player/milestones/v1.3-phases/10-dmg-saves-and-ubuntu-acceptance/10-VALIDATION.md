# Phase 10 validation

| Route | Required observation | Current state |
| --- | --- | --- |
| Installed Ubuntu container check | Exact installed SDK and pinned SDL, generated A78 and DMG fixtures, software rendering, audio submission, replacement, and fresh-process save controls. | Passed, including short-write, stale-writer, damaged record and cross-identity controls. |
| Managed Ubuntu desktop | Run the installed executable on actual Ubuntu 24.04 x86_64 GDM/X11. Verify real picker cancel, accept, failed and successful replacement, keyboard and focus loss, resize and fullscreen, audio behavior, save continuation and quit. Compare desktop and audio baselines after the run. | Passed on the original Ubuntu fixture. Desktop and audio baselines restored and the temporary SSH grant removed. |
| Hosted acceptance | Bind a tested LibFuturo commit and selected workflow to an authorized remote ref, pinned cores, package, fixtures, player binary, Ubuntu/toolchain and result. | Passed for the approved qualification branch and exact commit. [GitHub run](https://github.com/szTheory/libfuturo/actions/runs/47676397077) · [Verified receipt](evidence/linux-player-hosted.json) |

The [headless receipt](evidence/linux-player-headless.json) binds the moved executable, bundled SDL, generated inputs, installed SDK archives, and stable worktree fingerprints. The staged install and separate generated fixtures are in `build/linux-player-qualification/4175bfc97ee2/` in the local checkout.

## Managed fixture access

The original Ubuntu fixture passed the backend probe. Phase 8 removed its temporary SSH, reboot and IAM readback grants after qualification. The existing certificate-backed machine identity remains the preferred basis for the next route. The maintainer authorized one fixture-only SSH window. The operation used the cached administrator session for the grant and its removal, and the machine identity for runtime access. No fresh sign-in was needed.

The fixed grant and removal operation compared the deployed template to the exact clean and SSH-only projections and verified policy readback. Reboot and temporary IAM readback grants stayed absent. The runtime ran as the Ubuntu desktop user, checked the exact artifact bytes, and removed its staging directory on exit. The final run verified picker cancel, open, rejected and accepted replacement, X11 resize and fullscreen, keyboard pause and mute, playback, orderly quit, and a fresh-process DMG save update. It confirmed the same idle, unlocked console and the original audio baseline after testing. [Native receipt](evidence/linux-player-native-desktop.json)

The first audio assertion confused the player-side source format with PulseAudio's destination format. PulseAudio negotiated stereo at 48 kHz for both profiles. The updated check bound the live playback stream to the player process and recorded its actual format. The independent headless result covers A78 mono and DMG stereo at the player's source boundary. The picker retry allowed time for GTK path completion before confirmation.

Keep public ingress, root login, broad reusable shell access, and new guest service/package work outside this qualification route. Restrict the evidence to source, package, executable, generated fixture and sanitized result identities. Store private account and fixture identifiers only in the private access implementation. [Phase 8 native decision](../08-ubuntu-window-picker-audio-feasibility/08-MANAGED-DESKTOP-DECISION.md) · [Phase 8 grant removal](../08-ubuntu-window-picker-audio-feasibility/08-14-GRANT-CLEANUP-REVIEW.md)
