# GabbaBoy exact-source feasibility

**Result: GO to Plan 02, public LibFuturo consumer implementation.** This evidence establishes the selected v0.3.0 DMG source route and generated fixture only. It does not establish the LibFuturo adapter, installed package, wider game compatibility, another platform, hosted CI, or release.

## Exact route

- Upstream: `https://github.com/szTheory/gabbaboy.git`, version 0.3.0, commit `a3f3390451f9a893aa47475f15a722ada86daaa6`, clean fetched source tree.
- Platform: Darwin 25.6.0, arm64; Apple Clang 21.0.0; macOS SDK 26.5; CMake 4.4.3.
- Fixture source: `tests/installed-consumer/gabbaboy_fixture.h`; independent literals: `tests/installed-consumer/gabbaboy_oracle.h`; image hashes and derivations: [`tests/fixtures/gabbaboy/README.md`](../../../../../../tests/fixtures/gabbaboy/README.md).
- Source adapter/API declarations have not been added. Only the public GabbaBoy API is used by this probe; it does not inspect private core structs.

## Reproduction

```sh
cmake -S tests/gabbaboy-probe -B build/gabbaboy-probe \
  -DCMAKE_BUILD_TYPE=Debug \
  -DCMAKE_C_COMPILER="$(xcrun --find clang)" \
  -DCMAKE_OSX_ARCHITECTURES=arm64 \
  -DCMAKE_OSX_SYSROOT="$(xcrun --show-sdk-path)"
cmake --build build/gabbaboy-probe --target gabbaboy_probe --parallel 2
ctest --test-dir build/gabbaboy-probe -R '^gabbaboy_feasibility$' \
  --output-on-failure --no-tests=error
perl -e 'alarm 30; exec @ARGV' build/gabbaboy-probe/gabbaboy_probe --audio-phase-cycle
perl -e 'alarm 30; exec @ARGV' build/gabbaboy-probe/gabbaboy_probe --input-budget-debt-cycle
```

The final strict-warning build succeeded. After adding a direct `<48` debt assertion, the focused CTest passed in 0.60 seconds. Each long sweep runs under a 30-second command alarm and completed successfully.

## Measured behavior

| Route | Observed result | Meaning for the adapter |
|---|---|---|
| Base fixture, first run | `GBB_STOP_BUDGET`, consumed 140,448; 803 audio frames; generation 1 at 132,624 | First frame and first sample phase match separate literals. The first VBlank is 131,328 ticks after LCD enable; this fixture enables LCD at tick 1,296. |
| Base fixture, next run | `GBB_STOP_BUDGET`, consumed 140,448; 804 audio frames; generation 2 at 273,072 | Completion time advances by exactly 140,448. |
| Exact audio capacity 803 | `GBB_STOP_BUDGET`, consumed 140,448; 803 frames; canary untouched | Exact native capacity is accepted and writes remain bounded. |
| Short audio capacity 803 at a phase needing 804 | `GBB_STOP_OUTPUT_FULL` (numeric enum value 2), consumed 140,328; 803 frames; canary untouched | Native preflight can stop after internal progress. Do not claim whole-call rollback; LibFuturo must keep caller spans and public completion unchanged unless the complete result validates. |
| STOP entry | `GBB_STOP_STOPPED`, consumed 1,272; no completed frame | STOP is distinct from normal budget completion. |
| STOP without wake / release-only | `GBB_STOP_STOPPED`, each consumes 140,448; no frame/audio published | A release does not wake STOP; no output is inferred from elapsed wait. |
| Press then explicit STOP_WAKE | `GBB_STOP_BUDGET`, consumed 140,448; generation 1 at 413,528 with the expected shade marker | The stopped core can resume; preserve event ordering and do not latch STOP as a permanent adapter halt. |
| Input fixture, single-control sequence | Native consumption 140,448; 140,440; 140,440; frame completions 132,296; 272,744; 413,192 | Individual calls may leave an instruction tail, but frame completion remains exactly 140,448 apart. All eight controls were tested separately and together through visible patterns and P1 row values. |
| 2,048 audio phase intervals | 1,645,875 stereo frames total; 717 intervals of 803 and 1,331 of 804; final core clock 287,637,504 | Matches `2048 * 140448 * 48000 / 8388608`; both legal phase counts occur. |
| 2,048 input-frame intervals with tail carry | Max debt 16; final debt 16; consumed 287,637,488; 1,645,874 audio frames; generation 2,048; exact 140,448 frame deltas | `consumed + debt = 2048 * 140448`, with no overshoot. Source bounds any ordinary DMG instruction below 48 half-dots, so request is at most 140,495 and the 804-frame buffer bound still holds. The probe asserts debt `<48`. |

The audio capacity bound including carried tail is `ceil((140448 + 47) * 48000 / 8388608) = 804` stereo frames, or 1,608 interleaved scalar `int16_t` values. The public profile must keep half-dots private and set `core_ticks_valid=false`.

## Adapter completion rule

For one positive LibFuturo work unit, request `140448 + prior_debt` half-dots from GabbaBoy. Require normal `GBB_STOP_BUDGET`, `consumed <= request`, and `request - consumed < 48`; carry that residual privately. Do not round consumed time up or publish the residual as guest progress. Stage video and audio; publish one completed work unit only after the frame generation is fresh, frame completion advances exactly 140,448 from the last published frame, metadata and output counts validate, and caller capacity was sufficient. Any other result, stale frame, invalid extent/count, or STOP leaves caller spans and public completion unchanged. Started native calls can mutate core state, so make no internal rollback claim.

`GBB_STOP_OUTPUT_FULL`, `GBB_STOP_STOPPED`, `GBB_STOP_BUDGET`, and `GBB_FRAME_NOT_READY` were exercised as distinct outcomes. Other native error enums are not claimed as covered by this feasibility probe; Plan 03 handles adapter refusal/boundary coverage.

## Negative controls and limits

The focused probe checks a wrong shade, swapped stereo channels, wrong sample count, wrong generation/progress, omitted STOP wake, short-capacity canary, and exact-capacity canary. The controls reject their intended mismatch. Input coverage verifies all eight logical controls independently and as one batch.

The source result qualifies only GabbaBoy v0.3.0 DMG-CPU-B, the generated 32 KiB ROM-only fixtures, this macOS arm64 source build, and these named software observations. CGB/RGB555, broad game behavior, save persistence, snapshots, RTC host catch-up, browser/hardware use, other operating systems, hosted CI, and software publication remain unqualified and out of scope.
