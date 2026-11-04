---
status: resolved
trigger: "Relocated macOS host_timing aborts while initializing AVAudioPlayerNode with AVFAudio error `required condition is false: comp != nullptr`."
created: 2026-11-04
updated: 2026-11-04
---

# Debug Session: relocated host_timing AVFAudio component initialization

## Symptoms

- **Expected:** `host_timing` completes so the relocated host route proceeds to `host_audio` and the native-window tests.
- **Actual:** `host_timing` aborts while initializing `AVAudioPlayerNode`.
- **Error:** AVFAudio `required condition is false: comp != nullptr`.
- **Timeline:** Reproduced in saved runs `261104-ajd` and `261104-bj7` on 2026-11-04.
- **Reproduction:** `./scripts/check.sh`; the relocated host route stops at `host_timing`.

## Current Focus

```yaml
known_pattern_candidate: "AVFAudio component initialization inside the workspace sandbox — exact signature and previously established cause"
bug_class: "Bohrbug (deterministic within the sandbox; differential environment control)"
hypothesis: "The workspace execution sandbox prevents AVFAudio from initializing the AVAudioPlayerNode component used by host_timing; no host code defect is indicated."
test: "Match the current failure to the prior same-signature controlled run, compare source paths and use the existing outside-sandbox canonical run as a differential control."
expecting: "Identical host/audio code with sandbox-only failure and successful outside-sandbox timing/audio tests confirms an execution-boundary cause; an outside failure or changed host code would weaken it."
next_action: "session resolved and archived using the retained differential evidence; no new reproduction or product change is warranted"
reasoning_checkpoint:
  hypothesis: "The workspace execution sandbox prevents AVAudioPlayerNode component initialization; the same current-source installed consumer passes when the sandbox boundary is removed."
  confirming_evidence:
    - "Prior same-day narrow control used identical executable, generated fixture, installed artifacts and sanitized HOME/TMPDIR/PATH/DEVELOPER_DIR: sandbox failed, outside passed, sandbox failed again, then three bounded outside repeats passed."
    - "Current BJ7 failure has the same AVAudioPlayerNode initialization stack and no timeout; later outside-sandbox canonical host_timing and host_audio both pass."
    - "No installed-macos-host source changed between failed and successful canonical source commits; LFAudioOutput.m content hash is identical."
  falsification_test: "An outside-sandbox failure with the same artifacts, or evidence that the host/audio implementation changed between the runs, would falsify or materially weaken this diagnosis."
  fix_rationale: "No product source fix is warranted for an execution-boundary failure; perform required native AVFAudio checks through the already authorized outside-sandbox path and preserve the sandbox failure as environmental evidence."
  blind_spots: "The exact denied macOS service is not identified. The narrow prior control establishes focused host_timing behavior, while the current outside canonical run additionally establishes the relocated host route; no claim is made about other hosts or hosted CI."
  candidate_causes:
    - "environment: sandbox restrictions block AVAudioPlayerNode component discovery or initialization"
    - "code: host_timing or LFAudioOutput incorrectly initializes AVFAudio regardless of environment"
    - "data/config: wrong installed archive, generated fixture, or sanitized environment causes the abort"
  and_gate: "No; controlled prior comparison varied only the execution boundary and passed outside, failed inside, then passed outside repeatedly with identical inputs."
```

## Evidence

- timestamp: 2026-11-04
  observation: "Maintainer confirmed the expected/actual/error/timeline/reproduction fields above and asked to proceed with them."
  source: "conversation; saved run records under .planning/quick/261104-ajd-*/ and .planning/quick/261104-bj7-*/"
- timestamp: 2026-11-04
  observation: "AJD summary records a historical canonical ./scripts/check.sh failure where installed_macos_host aborted in host_timing while LFAudioOutput initialized AVAudioPlayerNode, with AVFAudio comp != nullptr. A later full canonical run outside the workspace sandbox passed the installed-host route and audio checks without source changes."
  source: ".planning/quick/261104-ajd-validate-and-reject-unsupported-or-misma/261104-ajd-SUMMARY.md; .planning/quick/261104-cop-run-one-full-canonical-check-outside-the/261104-cop-VERIFICATION.md"
  implication: "The observed difference already supports an environment/sandbox boundary over a deterministic host-timing defect; exact source/run provenance and a narrow control still need confirmation."
- timestamp: 2026-11-04
  observation: "The failed BJ7 nested CTest log records host_timing launching from /private/tmp/libfuturo-relocate.UTw88j/macos-host-build, then an uncaught AVFAudio exception at -[AVAudioPlayerNode init] via LFAudioOutput initWithManualRendering. Its process facts show exit 8, signal=none, timed_out=no, elapsed_seconds=2, ruling out the outer timeout as trigger. The failed report identifies source commit 0129d407d1ad94098b007f0c77cd7072937f6ce8; the COP verification identifies passing source commit 23299cc4bc285fc74fef59cf8d2c6144847d2c06, with 12/12 nested host tests passing, including host_timing and host_audio."
  source: ".planning/quick/261104-bj7-increase-the-outer-relocated-macos-host-/canonical-check.log; build/check/relocation-reports/host-failures/libfuturo-relocate.UTw88j/macos-host.process-facts.txt; .planning/quick/261104-cop-run-one-full-canonical-check-outside-the/261104-cop-VERIFICATION.md"
  implication: "The differential changes both execution environment and source identity; inspect intervening host/audio files before treating the control as decisive. Current constraints defer any new reproduction until Quick 261104-g20 completes."
- timestamp: 2026-11-04
  observation: "The Git diff between failed source commit 0129d407d1ad94098b007f0c77cd7072937f6ce8 and passing source commit 23299cc4bc285fc74fef59cf8d2c6144847d2c06 contains no changes under tests/installed-macos-host; LFAudioOutput.m has identical SHA-256 at both commits. The delta is planning evidence plus the relocated outer timeout change."
  source: "git diff --name-status and --stat between the two retained source commits; git show SHA-256 of LFAudioOutput.m at both commits"
  implication: "Source identity difference does not explain the changed AVFAudio outcome; environment remains the leading candidate."
- timestamp: 2026-11-04
  checked: "Prior resolved debug session and knowledge-base signature"
  found: "The archived same-day session .planning/debug/resolved/avfaudio-host-timing.md documents a narrow current-source differential using the same installed executable, fixture and sanitized HOME/TMPDIR/PATH/DEVELOPER_DIR: sandbox run failed, outside run passed, sandbox-after run failed, then three outside repeats passed. The exact signature matches this session."
  implication: "The known-pattern candidate is independently confirmed by an existing controlled reproduction; the precise denied macOS service remains unknown. No new run or speculative product change is needed."

## Eliminated

## Resolution

- root_cause: "The workspace execution sandbox prevents the native AVFAudio component initialization required by host_timing's AVAudioPlayerNode. The current repeated abort is at AVAudioPlayerNode init with comp != nullptr; a prior same-signature controlled narrow test isolated the sandbox boundary, and the retained outside-sandbox canonical run passes host_timing and host_audio. The precise denied macOS service was not traced."
- fix: "No source/test change warranted. Run scoped native AVFAudio verification through the authorized outside-sandbox tool path; keep sandbox failures recorded as environment failures."
- verification: "Confirmed from the same-day saved narrow differential: sandbox failure, outside pass, sandbox failure, three outside passes with identical artifacts/environment. Current retained outside-sandbox canonical source route passed all 12 host tests. No new tests run due active Quick constraint; full hosted qualification is outside this investigation."
- files_changed: []

## Prevention

- **Blameless causal branches:** Environment: the workspace execution sandbox blocks a macOS service needed to initialize `AVAudioPlayerNode`; the exact service is unknown. Code: the host implementation is unchanged across the compared source commits and the installed implementation succeeds outside the sandbox, so no product defect is indicated. Data/config: identical executable, fixture, and sanitized environment in the retained narrow differential rule these out as causes.
- **Why not caught:** The scoped native host checks were run within an execution environment that cannot provide the AVFAudio service. The existing test gate reports the initialization failure but cannot identify the sandbox restriction.
- **Recurrence guard:** Run scoped native AVFAudio checks through the already authorized outside-sandbox path. Keep failures from sandboxed AVFAudio initialization classified as environment evidence unless an outside-sandbox control also fails.
- **Scope limit:** The precise denied macOS service remains unknown. No product defect is indicated by the available controls; this diagnosis does not qualify other hosts or hosted CI.
