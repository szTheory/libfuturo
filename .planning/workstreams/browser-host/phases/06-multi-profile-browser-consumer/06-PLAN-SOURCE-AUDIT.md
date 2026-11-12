# Phase 6 plan source audit

The three plans run in order because they share the installed C/JS and evidence files. Each task modifies at most five files. Calibration factor is 1 with zero samples and low confidence; projected plan costs are 48k, 42k and 32k tokens. Discovery reuses committed release research and verified code patterns; no new library choice or dependency is required.

| Source | Item | Plan/task | Status |
|--------|------|-----------|--------|
| GOAL | Explicit NTSC/PAL consumer, correct output/save availability, no stale state | 01–03 | COVERED |
| REQ | BUILD-04 exact ordered two-profile installed artifact | 01 all; 03-01 | COVERED |
| REQ | HOST-06 labeled selector, public validation, fresh session | 01-02; 02 all; 03-01 | COVERED |
| REQ | HOST-07 complete PAL raster/palette, rational timing/audio, NTSC regression | 01-02; 02-01; 03 all | COVERED |
| REQ | HOST-08 no PAL media/storage, visible unavailable controls | 01-02; 02 all; 03 all | COVERED |
| RESEARCH | Package template/export/route/report ordered-set propagation | 01 all | COVERED |
| RESEARCH | Public descriptors, fixed maximum capacities, active result bounds, generated PCM oracle | 01-02; 02-01; 03-01 | COVERED |
| RESEARCH | Transition cleanup, async invalidation, canvas recreation | 02-02; 03 all | COVERED |
| RESEARCH | Distinct release PAL table, independent RGB oracle, MIT/BSD redistribution | 02-01; 03-01 | COVERED |
| RESEARCH | PAL early capability branch in JS and C, NTSC preservation | 01-02; 02 all; 03-02 | COVERED |
| RESEARCH | Focused tests versus installed execution; final/hosted gate limits | All plan verification sections | COVERED |
| CONTEXT | D-01 exact package/source/ordered set | 01 all; 03-01 | COVERED |
| CONTEXT | D-02 native labeled selector/NTSC default/public validation | 01-02; 02-01; 03-01 | COVERED |
| CONTEXT | D-03 disabled live selection/complete stopped reset | 02-02; 03 all | COVERED |
| CONTEXT | D-04 metadata/geometry/cadence/audio/input | 01-02; 02-01; 03-01 | COVERED |
| CONTEXT | D-05 PAL no media/storage or snapshots | 01-02; 02 all; 03-01 | COVERED |
| CONTEXT | D-06 exact released warm PAL palette | 02-01; 03-01 | COVERED |
| CONTEXT | D-07 independent pixel oracle and notices | 02-01; 03-01 | COVERED |
| CONTEXT | D-08 preserve incompatible rows and choices | 01-03; 02 all; 03-02 invariant; complete journey excluded as Phase 7 | COVERED |
| CONTEXT | D-09 focused checks and Phase 7 final route | All plans | COVERED |
| CONTEXT | D-10 existing job/dependencies/pins/route/resource gates | All plans | COVERED |

Source correction: PAL's public `lf_profile.input_mask` is `0x0000F1F1` in the adapter and existing installed PAL oracle. The accepted browser offered/tested joystick subset is `0x10`. Plans validate the real public mask, intersect it with the offered subset, and never change the public API or assert those values are equal.

Execution dependency graph: 06-01 creates the ordered installed package, selected public-descriptor bridge and identity fields; 06-02 consumes that interface to deliver the complete host; 06-03 consumes both to exercise real installed output and regressions. No same-wave file overlap exists. No new checkpoint or user setup is introduced.

Excluded by accepted scope: Phase 7 HOST-09 full old-build journey, VERIFY-04 final unfiltered qualification, DOC-03 measured guidance; PAL saves/snapshots, other browsers/platforms, hardware calibration, additional profiles, CI infrastructure and sibling-project operations. Hosted status remains pending; no unbound dispatch is planned. Validation sign-off remains draft until implementation evidence exists.
