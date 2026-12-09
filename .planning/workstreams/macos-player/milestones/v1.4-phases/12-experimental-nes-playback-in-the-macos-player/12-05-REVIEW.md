# Plan 12-05 Final Review

## Decision

**Pass.** The exact Nesturbator v0.1.20 package and release receipt passed LibFuturo's consumer and native player checks. The qualified app is installed, exact-bundle readback passed, and the installed app launched successfully and was left closed. The product remains labeled **Experimental NES** under the accepted phase scope.

## Provider and product identity

- Nesturbator v0.1.20 is the latest published release, at source `939bfbed1c72586fa101959794b60039f31754e8`.
- LibFuturo pins the immutable macOS arm64 archive and paired provider receipt by their exact SHA-256 digests. The release workflow's source identity and both attestations verified. This establishes which published bytes LibFuturo consumed; it does not replace LibFuturo's own behavior checks.
- The public relocated consumer passed before this native phase, and the native candidate reports the exact profile and package identity.
- Strict signature, designated requirement, arm64 architecture, executable identity, resource inventory and license notice hashes passed.

## Native and installed verification

- The full host-capable CTest suite passed **39/39**, including product launch, native audio, NES frame output, keyboard interaction, picker recovery, save lifecycle and installer controls.
- The same candidate passed `product_launch_smoke` outside the restricted workspace. Earlier Cocoa error 259 and AVFAudio component errors came from running LaunchServices/CoreAudio within the restricted Codex context; those errors did not indicate a corrupt app bundle.
- The native UI displayed the generated synthetic NROM frame. Its accessibility tree exposed the Experimental NES profile, control map and persistence limit. No personal ROM was opened.
- The installer passed fourteen isolated concurrency, late-active, unknown-process, rollback, placement-conflict, deferred-evidence and repeated-install cases. It rechecked the exact target before replacement and left the installed app closed.
- `verify-local-player-install.py` passed against the candidate and `~/Applications/LibFuturo.app`, confirming matching bundle files, executable, notices and signature. Launching the installed app showed the no-content screen and Open/Mute controls; it was closed afterward.

## Review notes

The interface uses standard AppKit controls and keeps the main play area dominant. The bottom status area contains profile provenance, keyboard hints and audio status; the accessibility readback confirms the control and persistence details remain available. The final UI audit found no playback blocker (20/24). It recommends a more discoverable visible save-loss warning, neutral idle controls before a system is selected, and footer wrapping at narrower widths. The accepted spec requires the save warning in profile help; it is present there and in the guide, so these are follow-up polish items rather than acceptance gaps.

## Remaining product limits

- The route stays explicitly **Experimental NES**. This phase demonstrates the pinned package and generated-fixture host behavior; it does not establish broad title/board compatibility, persistent NES saves, or a public release.
- Users can now try local `.nes` content in the installed app. User-ROM behavior remains to be established through ordinary dogfooding; no user ROM was used as a test fixture.

## Review disposition

No blocking findings. The initial LaunchServices and audio failures were resolved by using the required host-capable test context; the app, package and tests did not need to be weakened or changed to bypass those checks.


[Detailed UI review](12-UI-REVIEW.md).
