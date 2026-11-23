# Phase 11 Linux UI Review

**Reviewed:** 2026-11-21  
**Mode:** Operate; refinement against [11-UI-SPEC.md](../11-UI-SPEC.md)  
**Source:** current `examples/web-player` source and the exact empty-player capture in [11-06-linux-ui-capture.json](11-06-linux-ui-capture.json)  
**Assessments:** two independent, read-only design and evidence reviews; synthesized only after both returned.

Detector result:

Unavailable. `command -v impeccable` returned no executable in PATH; no deterministic detector result exists, and this must not be read as a clean scan. The skill context had already been loaded earlier in this session. The critique playbook and rubric were followed, and the two independent assessments inspected source and captures. No live overlay or extra browser launch was used.

Source assessment:

The source declares the UI-SPEC system sans-serif stack, but both Linux screenshots visibly render monospaced text. This is a rendered observation; the reason is unknown and may be container font resolution. Check this at the next supported native or hosted rendering opportunity before changing the approved font contract.

Concrete source mismatches against the approved UI-SPEC:

- **P2 — narrow control height:** `.button-small` sets a 40px minimum height; the spec requires controls to remain at least 44px at 320 CSS px. This affects the Resume audio control when it appears; it is absent from the empty-state captures.
- **P2 — modified keyboard shortcuts:** the playfield keydown handler excludes Alt/Ctrl/Meta but does not exclude Shift, although the spec says modified browser shortcuts must not be captured.
- **P3 — profile label:** `index.html` says `Muhtari · NTSC · two-button controls`; the spec calls for `Atari 7800 · NTSC`.
- **P3 — status copy:** `player.mjs` says `A78 selected. Start a session when ready.`; the spec says `A78 selected. Start a session when the emulator is ready.`
- **P3 — two accented actions after selection:** source keeps the file-picker button accented while the selected-file state accents Start. The spec reserves accent for the current primary progression action. This state was not captured; verify it with the next permitted isolated rendering before changing CSS.

The empty-state screenshots themselves show one clear next action, reassuring local-only copy, an explicit ready status, and a narrow layout that visibly stacks the controls above the playfield. The 320px report recorded `documentElement.scrollWidth=305` against `window.innerWidth=320`; this is the plan's requested check, but without `clientWidth` it can miss overflow up to the scrollbar width. The image shows no obvious horizontal clipping, but strict absence of horizontal overflow is not proven by that measurement. The Linux text rendering also looks monospaced despite the declared sans-serif stack; platform-native typography remains unassessed.

Rendered evidence:

- [1200x900 CSS-pixel PNG](11-06-linux-ui-1200x900.png): 1200x900 image, DPR 1, visual viewport scale 1; SHA-256 `b9cd2c592ffd54a05495b7e8900236727ebfaf9a28a3457bccb2052f4b73d25a`.
- [320x900 CSS-pixel PNG](11-06-linux-ui-320x900.png): 320x900 image, DPR 1, visual viewport scale 1; SHA-256 `c10b3e61870fe5ca56d323a0010368a3c4ee2a9e0bec439589ae44b854ba15b4`.
- Both are from one network-disabled Linux/amd64 container and `HeadlessChrome/157.0.8103.50`, at initial browser zoom, with the current bundle `d19ecaa1cd085d94412758d34408aec6ca9f10e5a649e7168cae64d2910cc64f`. The report binds both images to the same six served-asset digests, build report, browser archive, readiness state, and confirmed process/container cleanup.
- No file was selected, no filename was shown, and Start was not clicked. These images show only the ready empty player. Browser-native controls can differ by platform and locale.

## Usability snapshot

Scores are reviewer judgment from the empty state and source inspection only (0–4; not usability-test results):

| Heuristic | Score | Evidence note |
|---|---:|---|
| Visibility of system status | 4 | Ready status is visible; later states were not rendered here. |
| Match to real world | 3 | Main action and local-file wording are clear; profile/status copy differ from the spec. |
| User control and freedom | 3 | Native file selection is familiar; reset/stop behavior was not exercised in this capture. |
| Consistency and standards | 2 | Copy differences and selected-state accent treatment need alignment. |
| Error prevention | 3 | Start is disabled before a file is selected; error/retry states are not shown. |
| Recognition rather than recall | 4 | The file action and playfield keyboard instructions are visible. |
| Flexibility and efficiency | 3 | Keyboard play is documented, but modified-key behavior and actual keyboard use were not observed. |
| Aesthetic and minimalist design | 3 | Layout is restrained and orderly; Linux typography renders monospaced. |
| Error recognition and recovery | 3 | Source has adjacent file error copy, but no error state was captured. |
| Help and documentation | 3 | Inline play instructions are visible; no broader help route is in this scope. |

Cognitive-load checklist: 0–1 apparent failures in the empty state. The task is chunked into status, file selection, and playfield; only one action is available before a file is selected. This does not assess post-selection or error states.

Relevant personas: **Jordan** (first-time player) can identify the local file action and sees reassurance that bytes stay in the tab; the mismatch between the two approved and rendered status/profile strings adds avoidable wording drift. **Sam** (keyboard and screen-reader user) sees the documented playfield keys, but focus indication, keyboard traversal, modified shortcuts, announcements, and actual 200% zoom were not exercised. The design review cannot sign off those behaviors.

**Strengths:** the page is focused on the player; the empty state explains local-only handling; the narrow screenshot visibly stacks without obvious clipping.  
**Priority:** correct the 44px control and Shift-modifier gaps, align the two strings, and recheck the selected-state emphasis and Linux font rendering. Do not broaden the accepted UI contract as a side effect.

**Emotional journey:** the ready message and local-only explanation reassure users before file selection. Selection, playback, failure, and recovery were not part of this capture, so the later confidence/recovery arc is not assessed.  
**Provocative question:** should a future isolated capture include a selected-but-not-started state so action hierarchy can be checked without entering gameplay?

Native macOS qualification: not-run
Actual 200% browser zoom: not-run
Keyboard journey: not-run
Screen-reader, gameplay, audio, and hosted qualification: not-run / pending

`rendered_ui_signoff` remains `not-run`. Phase 11 remains `gaps_found`; current Linux screenshots add visual evidence but do not close ACCESS-01 or VERIFY-07. No product source was changed by this review.

Questions skipped: this plan records evidence and follow-up polish only; it introduces no product-contract decision.

## Adversarial implementation review (2026-11-22)

The initial adversarial code review found five harness gaps. The helper now rechecks the exact evidence directory for symlinked parents before reads and publication; the finalizer requires the requested run ID and a failed screenshot-publication stage; PNG checks validate bounded chunks, CRCs, image data, and the end marker; source-bundle setup failures can be recorded as `not-run`; and schema v2 captures require the 320px scroll width and `clientWidth` measurements and validate their relationship. Legacy schema v1 evidence remains readable without inventing a measurement.

The already captured schema v1 report predates the stronger `clientWidth` observation, so it remains honestly documented as `scrollWidth=305` against `innerWidth=320`, with the limitation above. The original one-browser run was not repeated. The current report and both PNGs passed the strengthened validator after these code changes; the exact fix dispositions are in [11-06-REVIEW.md](../11-06-REVIEW.md).
