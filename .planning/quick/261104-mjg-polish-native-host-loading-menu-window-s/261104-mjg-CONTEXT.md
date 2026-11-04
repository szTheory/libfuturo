# Quick Task 261104-mjg: Polish native host loading, menu, window sizing, and playback startup feedback - Context

**Gathered:** 2026-11-04
**Status:** Ready for research and planning

<domain>
## Task Boundary

Improve the LibFuturo-owned macOS AppKit host's content/loading feedback, Open action behavior, minimum usable window size, and playback-start error copy. This is a candidate-independent GSD Quick on a separate worktree; Phase 9 and the Nesturbator release gate remain parked.

</domain>

<decisions>
## Implementation Decisions

### Content and loading feedback
- Make the no-content state and active opening state visible and accessible.
- Retain the controller legend and give a useful ready/loaded state after the first current-generation frame is presented.
- Do not let stale load or presentation callbacks overwrite the state for a newer content generation.

### Open action
- Keep the Open button and File > Open / Cmd+O availability consistent with the same state predicate.
- When opening, closing, or a modal action makes Open unavailable, the keyboard equivalent must not silently invoke a guarded no-op.
- Preserve native AppKit behavior and existing retry paths.

### Window sizing
- Set a supported minimum content size based on the existing manually positioned display, footer and Open action, and verify the smallest supported size.
- Do not add a UI/layout dependency or redesign the host.

### Playback-start errors
- Distinguish playback/scheduler startup failures from content read/load failures and retain a clear recovery path.
- Do not add mute, volume or other audio controls in this task.

### Verification and scope
- Add focused regression coverage and run the relevant local macOS host checks in this worktree.
- Keep all changes in the LibFuturo host/tests/docs. Do not edit Nesturbator, change the public API/ABI, run upstream CI, or alter Phase 9 evidence.
- Do not repeat the full canonical route unless the plan shows it is required to validate this UI slice.

</decisions>

<specifics>
## Specific Ideas

Use existing AppKit controls and the existing host smoke/test infrastructure. Keep the current palette and game presentation unchanged. Expose state accessibly without announcing per-frame changes.

</specifics>

<canonical_refs>
## Canonical References

- `.planning/milestones/v1.2-MILESTONE-AUDIT.md`
- `.planning/milestones/v1.2-phases/07-silent-interactive-host/07-UI-REVIEW.md`
- `.planning/milestones/v1.2-phases/08-native-audio-output/08-UI-REVIEW.md`
- Apple AppKit `NSMenuItemValidation`, `NSWindow.contentMinSize`, and accessibility announcement documentation, linked from the research artifact.
</canonical_refs>
