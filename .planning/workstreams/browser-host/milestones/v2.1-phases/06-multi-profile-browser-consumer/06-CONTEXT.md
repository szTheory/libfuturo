# Phase 6: Multi-Profile Browser Consumer - Context

**Gathered:** 2026-11-11  
**Status:** Ready for planning

<domain>
## Phase Boundary

Deliver one relocated browser package and consumer that supports the exact Muhtari v0.12.0 NTSC and PAL profile/configuration pairs through a visibly labeled selector. The selected profile controls validation, input, video geometry and color mapping, rational pacing, audio bounds, and save availability. Switching profiles clears the prior guest/session state. Preserve the existing NTSC persistence behavior; PAL saves, media, and machine snapshots remain unsupported.

Phase 6 establishes focused consumer behavior. Phase 7 owns the final canonical browser qualification, old-build save compatibility journey, and updated guidance.
</domain>

<decisions>
## Implementation Decisions

### Package and profile contract
- **D-01:** Keep one web package and one relocated consumer, with the exact ordered pairs `muhtari-ntsc-v2` / `muhtari-ntsc-battery-diagnostic` and `muhtari-pal-v1` / `muhtari-pal-joystick-default`, pinned to Muhtari v0.12.0/API 8 commit `363b2e338f69ad7a71c4c7df93f76eea6e6fed0a`. Include the ordered set in package identity/build fingerprint.
- **D-02:** Use a visible native selector labeled for NTSC/PAL, default to NTSC, and validate the selected profile/configuration through the public API before content reads or guest advancement. Never infer region from file names or bytes.

### Profile changes and host behavior
- **D-03:** Disable profile selection while running or paused. When stopped, switching profiles destroys the old instance exactly once, invalidates callbacks, clears loaded content and persistence state, stops audio and discards queued samples, resets cadence phase, clears/recreates canvas and image storage, and requires fresh content selection.
- **D-04:** Derive geometry, cadence, audio limits, and input availability from validated public metadata. Use the existing maximum-capacity buffers for the two supported profiles (320×292 pixels and 962 audio samples), while enforcing the selected profile's active extents. Validate PAL's public `input_mask` as `0x0000F1F1`; the browser may offer/test its currently accepted `0x10` joystick subset, and must never treat that subset as the full public mask. Browser animation callbacks schedule work; they are not evidence of physical display cadence.
- **D-05:** Branch on PAL's no-media capability before media copy, save identity construction, restore lookup, and IndexedDB open/access. Keep save controls visible but disabled with a plain explanation that battery saves are unavailable for PAL. Keep browser machine snapshots unsupported.

### PAL pixel colors and licensing
- **D-06:** Map PAL INDEX8 pixels with the warm PAL table from the exact released Muhtari v0.12.0 source. The public LibFuturo video contract returns INDEX8 pixels but no RGB palette metadata, and Muhtari defines a distinct PAL table; using the existing NTSC table would produce incorrect browser colors.
- **D-07:** Keep the copied table small and dependency-free. Preserve the upstream attribution and BSD-3-Clause terms that apply to the palette, alongside the Muhtari MIT notice where the derived source's SPDX expression requires it. Add a deterministic pixel oracle that distinguishes PAL mapping from NTSC and checks representative/all table values against the release-bound source. Make no hardware color-calibration claim.

### Save compatibility and verification
- **D-08:** Preserve same-content v0.11.1 IndexedDB rows and the existing explicit choices to start without saving or delete the selected incompatible row. Never automatically migrate, overwrite, or delete. After explicit deletion, retain proof that the v0.12.0 NTSC save/reload path works; this end-to-end compatibility journey belongs to Phase 7.
- **D-09:** Add focused deterministic checks for profile identity/query, validation before reads/advance, session reset, geometry/canvas recreation, cadence/sample bounds, the exact public PAL input mask plus browser offered-key subset, PAL palette, and zero PAL media/IndexedDB operations. Keep Phase 7's single unfiltered canonical route at the actual relocated consumer and pinned Chrome boundary; do not repeat it for planning-record reconciliation.
- **D-10:** Keep the existing browser row and single workflow job. Add no dependency, duplicate job, scenario retry, cache, shard, or timeout change without measured evidence that it improves the current critical path while preserving the same route and artifact gates.

### Role review synthesized in auto discussion
- Product and host users: explicit region selection, clear save availability, fresh state after changes, and truthful bounded support claims.
- Accessibility/design: use a native control with an associated visible label; retain visible save controls but communicate why PAL saving is unavailable.
- Package/FFI: bind the profile set in package identity, query public metadata, and stop unsupported media work at both host and C-wrapper boundaries.
- Rendering/timing/audio: resize only at controlled profile transitions, recreate `ImageData`, use rational cadence, reset phase on switch, and clear queued audio.
- Security/licensing: preserve incompatible stored saves, avoid content identifiers in reports/logs, and carry palette provenance and license notices.
- CI/operations: use focused local checks during development and the existing canonical command for final qualification; current historical timings do not justify extra infrastructure.

### the agent's Discretion
- Choose the smallest existing consumer/test seams that cover the locked behavior without adding production APIs or dependencies.
- Keep the existing NTSC palette path unchanged and verify it as a regression.
- Use local Docker and the pinned browser route for useful repeatable feedback; hosted evidence remains pending until the exact tested source/ref/workflow is bound.

</decisions>

<canonical_refs>
## Canonical References

### Product scope and decisions
- `.planning/workstreams/browser-host/REQUIREMENTS.md` — v2.1 requirements, compatibility rules, and scope limits.
- `.planning/workstreams/browser-host/ROADMAP.md` — accepted phase boundaries, success criteria, and hosted/release gates.
- `.planning/workstreams/browser-host/milestones/v2.1-MILESTONE-CONTEXT.md` — milestone alternatives, exact identities, save compatibility, and verification boundary.
- `.planning/WORKFLOW.md` — standing autonomous progress, external-gate, verification, CI-efficiency, and release defaults.
- `CMakeLists.txt` and `cmake/libfuturoWebConfig.cmake.in` — Web package identity, fingerprint inputs, and installed metadata.

### Existing consumer and verification
- `tests/web-consumer/consumer.c` — installed public C consumer and profile/configuration queries.
- `src/muhtari_adapter.c` and `tests/installed-consumer/muhtari_pal_oracle.h` — exact PAL public input mask (`0x0000F1F1`) and independent PAL fixture oracle; `0x10` is one tested input bit.
- `tests/web-consumer/consumer-host.js` — browser host, NTSC palette, rendering, pacing, audio, input, and persistence seams.
- `tests/web-consumer/consumer.html` — browser controls and canvas.
- `scripts/check-browser-package.sh` — canonical package/browser validation command.
- `.github/workflows/browser.yml` — existing browser job/CI arrangement; preserve the current single-job gate.

### Release-bound PAL source and license
- `https://github.com/szTheory/muhtari/blob/363b2e338f69ad7a71c4c7df93f76eea6e6fed0a/host/palette.c` — exact v0.12.0 warm NTSC/PAL tables and SPDX expression.
- `https://github.com/szTheory/muhtari/blob/363b2e338f69ad7a71c4c7df93f76eea6e6fed0a/THIRD-PARTY-NOTICES.md` — palette upstream provenance and required BSD-3-Clause notice.
- No additional external specifications are required; core, browser, and accessibility references are retained in `.planning/workstreams/browser-host/research/v2.1-browser-pal/SUMMARY.md`.
</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- `consumer-host.js` already owns the NTSC palette conversion, canvas `ImageData`, frame scheduler, bounded audio queue, keyboard input, and IndexedDB lifecycle.
- The installed C consumer already queries the public LibFuturo profile contract and provides the seam for installed-package proof.
- `check-browser-package.sh` runs the relocated package against the pinned browser through the existing Node/CDP harness.

### Established Patterns
- Keep test and product dependencies flat; browser automation uses Node built-ins and CDP.
- Evidence is tied to exact source/build, fixture, browser, and served artifacts. Reports omit filenames, paths, and ROM bytes.
- Save identity includes the exact core/build/profile/configuration; incompatible rows are preserved until explicit user deletion.

### Integration Points
- Profile metadata flows from the C consumer into host geometry, scheduler, audio, input, and save capability decisions.
- The canvas backing dimensions and `ImageData` must transition together when changing between NTSC and PAL.
- PAL palette selection sits between INDEX8 guest bytes and browser RGBA canvas pixels.
- The host's capability branch must prevent media/IndexedDB work before it reaches the C media-copy call; the C wrapper independently refuses unsupported PAL media.
</code_context>

<specifics>
## Specific Ideas

- Preserve the NTSC-first experience and persistence suite while making PAL explicit and visibly bounded.
- Use the exact released PAL color table and test actual rendered RGB pixels, not only metadata or palette-table presence.
- Do not treat `requestAnimationFrame` frequency as a physical display refresh-rate claim.
</specifics>

<deferred>
## Deferred Ideas

- PAL saves/media and browser machine snapshots require their own capability and recovery proof.
- Other browsers, mobile devices, hardware calibration, additional Muhtari profiles, and broad portability claims require separate exact consumers and evidence.
- New CI infrastructure is deferred unless current timings identify a meaningful critical-path cost.
</deferred>

---

*Phase: 6-Multi-Profile Browser Consumer*
*Context gathered: 2026-11-11*
