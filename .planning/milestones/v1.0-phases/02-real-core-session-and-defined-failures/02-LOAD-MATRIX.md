# Phase 02 finite load matrix

Planning contract, 2026-11-01. No case below has been run by this planning task. Implements D-01–D-12; CORE-03 remains pending. This artifact fixes generation inputs, classifications, observations and limits before execution. The existing three plans and their evidence remain historical.

## Source and oracle authority

The acquired public dependency was inspected read-only: origin `https://github.com/szTheory/nesturbator.git`, clean tree, full HEAD `2338608ab184f040620a30d17756f5e06a42d4e3`. The reference is that revision's `src/cartridge.c` (`nes2_rom_size`, `nes2_ram_size`, `board_profile_ok`, `validate_image`, `nesturbator_load_cartridge`) and embedded `CMakeLists.txt`. This is declared dependency source, not a sibling checkout. The public contract is `docs/contract.md` LC-LOAD-01/LC-OWN-01/LC-ERROR-01 plus `docs/nesturbator-profile.md`. Expected statuses below are authored from those sources; test code stores literal descriptors, never asks a second parser or the parser under test to compute its own expected answer. No parser algorithm is copied.

`OK`, `INVALID`, `UNSUPPORTED`, `LIMIT`, `RESOURCE` mean `LF_OK`, `LF_INVALID_ARGUMENT`, `LF_UNSUPPORTED`, `LF_LIMIT_EXCEEDED`, `LF_RESOURCE_EXHAUSTED`. All listed alternatives expand in written order; IDs are `ROW-01`, `ROW-02`, etc., including singletons. No Cartesian products except those explicitly stated. Each expansion gets one immutable expected status, generated extent/header and postcondition record. Any disagreement must be investigated against the contract/source; changing a literal to observed output is forbidden.

## Deterministic recipe and limits

- Recipe revision `lf-load-matrix-1`; no PRNG or seed. Zero header; magic `4e 45 53 1a`; default iNES image `I(m,P,C,b,t)` or NES 2 image `N(m,s,P,C,W,V,b,t)`. Sizes P/C/W/V below are KiB. P is PRG ROM, C is CHR ROM; `R` means zero CHR ROM and 8 KiB CHR RAM (NES 2 byte 11 low nibble 7; implicit for iNES). W is volatile PRG RAM, V is NVRAM. Other header fields zero. `b` battery and `t` trainer are 0/1; defaults zero. Mapper low nibble is byte 6 high nibble, upper mapper bits use byte 8 low nibble only for NES 2; byte 7 is `08` for NES 2 and zero for iNES. Linear counts use 16 KiB PRG / 8 KiB CHR units. Explicit exponent rows override bytes 4/5/9. RAM shifts are specified explicitly when not 0/8/16/32 KiB (shifts 0/7/8/9).
- Baseline `B=I(0,16,8,0,0)`; baseline `Q=N(0,0,16,8,0,0,0,0)`. Unless stated, a row builds the exact generated extent from its declared sizes. Encode nonintegral bank sizes using explicit exponent bytes: PRG8=52, PRG24=53, CHR1=40, CHR4=48, CHR24=53 (decimal bytes, corresponding size nibble f). Only explicit header-only cases use a 16-byte actual span for a huge/invalid declaration. This avoids attempting enormous allocations while preserving a real accessible declared **request** span.
- Nonexecutable classification payload byte at absolute file offset i is `(17*i+3) mod 256`; trainer uses the same formula. The generator fills the actual accessible span, applies header overrides last, and does not execute any classification payload, including accepted shapes. Caller content, records and NUL-terminated configuration strings have 32-byte `a5`/`5a` surrounding canaries. Compare their entire readable/writable-appropriate extents after the call, using deterministic regeneration/chunk comparison for large spans; no short allocation masquerades as a large C span.
- The 61 rows expand to exactly 307 static classification descriptors (66 A/H admission/header cases, 241 remaining cases). Freeze this count in the compiled manifest and assert equality with executed case IDs, with no duplicates/missing rows. A hard ceiling of 384 permits only explicitly reviewed deterministic additions, never automatic case discovery. At most 21 allocation layout classes, 32 observed candidate allocation positions per class, and 1,344 injected refusal attempts (21*32*2 histories). The inspected pin has one candidate allocation; record its observed count, but never discard additional observed positions up to the fixed ceiling. Exceeding any ceiling fails with `load_corpus: bound_exceeded` and leaves the gap open; it does not prune cases or auto-renew bounds.
- Largest actual content span 67,108,865 bytes; largest accepted classification span is below 4.1 MiB; one candidate buffer at a time. Test-owned requested live storage ceiling 96 MiB, allocator live-entry capacity 128, candidate-call ceiling 32, per-allocation ceiling 8 MiB for valid layout classes. Record fixed core/adapter instance allocations separately; ASan shadow/runtime virtual address reservations are not represented as test-owned bytes or an RSS promise. Use sequential cases, no worker threads, cache or randomized repeats.
- Every refused descriptor runs once on an unloaded instance and once on a fresh battery-backed same-history pair (except NULL instance, where no session exists). Loaded pair: the unchanged original MMC1 fixture from `tests/nesturbator_save_fixture.h`, 3 matched warmup frames, pending masks `0001`, then 3 matched continuation frames with masks pending/`0100`/`0000`. At most 6 frames per instance per refusal, 12 across a pair; no trial loops. Allocation cases use the identical history rule. Warmup or continuation mismatch fails, rather than extending the bound.
- Source corpus CTest timeout 180 seconds; oracle wrapper children each 15 seconds, total CTest 50 seconds; instrumentation-evidence check 15 seconds; focused installed child 30 seconds within the existing 300-second relocation route. Existing configure 300 / build 180 second bounds and existing regression timeouts remain. Measure configure/build/CTest/relocation and corpus elapsed times once per final canonical route; exceeding a bound is failed evidence, not permission to increase it.

## Static classification rows

Each table Count is the number of static descriptors. `all INVALID` is a literal expected list, not a runtime classifier. Separate positive execution/replacement rows follow.

| Row | Concrete generation inputs / overrides | Expected statuses in order | Count |
|---|---|---|---|
| A01 | B; request NULL; request struct_size 0 / sizeof-1 / sizeof+1 | all INVALID | 4 |
| A02 | B; result NULL; result struct_size 0 / sizeof-1 / sizeof+1 | all INVALID | 4 |
| A03 | content NULL,size=1; B,size=0; NULL,size=0 | all INVALID | 3 |
| A04 | B config empty string / `unknown` / NULL / `nesturbator-default` | UNSUPPORTED, UNSUPPORTED, OK, OK | 4 |
| A05 | B header and deterministic trailing bytes; actual spans 67108863 / 67108864 / 67108865 | INVALID, INVALID, LIMIT | 3 |
| A06 | unknown config+67108865-byte span; NULL content+67108865 extent; bad request size+unknown config; bad result size+bad request; NULL instance+valid request/result | UNSUPPORTED, INVALID, INVALID, INVALID, INVALID | 5 |
| H01 | B; independently XOR 01 into magic bytes 0 / 1 / 2 / 3 | all INVALID | 4 |
| H02 | B truncated to actual spans 1 / 15 / 16 bytes | all INVALID | 3 |
| H03 | B byte7=04 / 0c; Q unchanged | INVALID, INVALID, OK | 3 |
| H04 | B byte6 OR 08; B byte6 OR 01; I(0,16,8,0,1) | INVALID, OK, OK | 3 |
| H05 | B byte7 low bits 1 / 2 / 3; Q byte7 low bits 1 / 2 / 3 | all INVALID | 6 |
| H06 | B then Q; byte7 OR 10 / 80 for each (explicit 2*2) | all INVALID | 4 |
| H07 | B; independently byte 8 / 9 / 10 / 11 / 12 / 13 / 14 / 15 = 01 | all INVALID | 8 |
| H08 | Q byte12=01 / 02 / 03 / ff; byte13=01 / ff; byte14=01 / ff; byte15=01 / ff | all INVALID | 10 |
| H09 | Q byte8 low nibble=1 / f (mapper 256 / 3840) | all INVALID | 2 |
| S01 | N(0,0,P,8,0,0), P=0 / 16 / 32 / 48 | INVALID, OK, OK, INVALID | 4 |
| S02 | N(0,0,16,C,0,0), C=0 / 8 / 16; C=0 explicitly has no CHR RAM | INVALID, OK, INVALID | 3 |
| S03 | N mapper 2 PRG linear counts 256 / 257 / 3839; CHR=R; first two exact extents, last header-only | OK, INVALID, INVALID | 3 |
| S04 | N mapper 4 CHR linear counts 256 / 3839; PRG=32, header-only | all INVALID | 2 |
| S05 | Q PRG exponent byte9 low=f, byte4=56 / 60 / 57 / 00 / fc / ff; first 4 exact extents, last 2 header-only | OK, OK, INVALID, INVALID, INVALID, INVALID | 6 |
| S06 | Q CHR exponent byte9 high=f, byte5=52 / 53 / 00 / fc / ff; first 3 exact extents, last 2 header-only | OK, INVALID, INVALID, INVALID, INVALID | 5 |
| S07 | Q both exponents byte9=ff, byte4=56,byte5=52 | OK | 1 |
| S08 | N mapper 2 CHR=R PRG exponent byte4=52 / 76 / 88 / 89 (4 / 512 / 4096 / 12288 KiB); final header-only | INVALID, OK, OK, INVALID | 4 |
| S09 | Q PRG linear+CHR exponent52; Q PRG exponent56+CHR linear | all OK | 2 |
| B00 | N mapper 0 (P,C,s)=(16,8,0)/(32,8,0)/(16,R,0)/(32,R,0) | all OK | 4 |
| B01 | N mapper 0 (P,C,s)=(16,8,1)/(0,8,0)/(8,8,0)/(48,8,0)/(16,16,0)/(16,32,0)/(16,1,0); exponent CHR1 KiB for final | all INVALID | 7 |
| B20 | N mapper 2 (P,C,s)=(16,8,0)/(48,R,1)/(4096,R,2)/(16,R,2)/(4096,8,0)/(48,8,1) | all OK | 6 |
| B21 | N mapper 2 (P,C,s)=(0,R,0)/(8,R,0)/(24,R,0)/(4112,R,0)/(16,R,3)/(16,16,0) | all INVALID | 6 |
| B30 | N mapper 3 (P,C,s)=(16,8,0)/(32,8,1)/(16,16,2)/(32,16,0)/(16,32,1)/(32,32,2) | all OK | 6 |
| B31 | N mapper 3 (P,C,s)=(16,R,0)/(16,0,0)/(16,4,0)/(16,64,0)/(8,8,0)/(48,8,0)/(16,8,3); C0 has no RAM, C4 exponent | all INVALID | 7 |
| B70 | N mapper 7 (P,C,s)=(32,R,0)/(96,R,1)/(256,R,2) | all OK | 3 |
| B71 | N mapper 7 (P,C,s)=(0,R,0)/(16,R,0)/(48,R,0)/(288,R,0)/(32,8,0)/(32,R,3); plus P32,C0 with CHR-RAM shift6 | all INVALID | 7 |
| B10 | N mapper 1 sub0,W=V=0; (P,C)=(32,8)/(64,8)/(128,8)/(256,8)/(512,8)/(32,16)/(32,32)/(32,64)/(32,128)/(32,R); plus sub5,P32,C8 | all OK | 11 |
| B11 | N mapper 1 sub0 unless stated; (P,C)=(16,8)/(48,8)/(1024,8)/(32,4)/(32,24)/(32,256)/(512,16); sub1,P32,C8; sub5,P64,C8 | all INVALID | 9 |
| B12 | N mapper 1 P32,C8; (W,V,b)=(0,0,0)/(8,0,0)/(16,0,0)/(32,0,0)/(0,8,1)/(0,16,1)/(0,32,1)/(8,8,1); plus P512,C=R,W0,V32,b1 | all OK | 9 |
| B13 | N mapper 1 P32,C8; (W,V,b)=(64,0,0)/(4,0,0)/(0,4,1)/(16,8,1)/(32,8,1)/(0,0,1)/(0,8,0); plus C16,(W,V,b)=(16,0,0)/(0,32,1); plus C8,CHR-NV shift7 | all INVALID | 10 |
| B40 | N mapper 4 (P,C,s)=(16,8,0)/(32,8,4)/(64,8,0)/(128,8,4)/(256,8,0)/(512,8,4)/(32,256,0)/(32,R,4), W=V=0 | all OK | 8 |
| B41 | N mapper 4 P32,C8,sub0; (W,V,b)=(0,0,0)/(8,0,0)/(0,8,1); plus sub4,C=R,W0,V8,b1 | all OK | 4 |
| B42 | N mapper 4 (P,C,s)=(8,8,0)/(48,8,0)/(1024,8,0)/(32,4,0)/(32,24,0)/(32,512,0)/(32,8,1)/(32,8,3)/(32,8,5) | all INVALID | 9 |
| B43 | N mapper 4 P32,C8; (W,V,b)=(4,0,0)/(16,0,0)/(0,4,1)/(0,16,1)/(0,0,1)/(0,8,0)/(8,8,1); plus CHR-NV shift7 | all INVALID | 8 |
| B50 | N unsupported mapper 5 / 6 / 8 / 15, P32,C8,sub0 | all INVALID | 4 |
| R01 | N mapper 1 P32,C8,W shifts 0 / 1 / 6 / 7 / 8 / 9 / 10 / 15; V0,b0 | OK, INVALID, INVALID, OK, OK, OK, INVALID, INVALID | 8 |
| R02 | N mapper 1 P32,C8,V shifts 0 / 1 / 6 / 7 / 8 / 9 / 10 / 15; W0,b=0 only for shift0,1 otherwise | OK, INVALID, INVALID, OK, OK, OK, INVALID, INVALID | 8 |
| R03 | N mapper 4 P32,C8,W shifts 0 / 1 / 6 / 7 / 8 / 9 / 10 / 15; V0,b0 | OK, INVALID, INVALID, OK, INVALID, INVALID, INVALID, INVALID | 8 |
| R04 | N mapper 4 P32,C8,V shifts 0 / 1 / 6 / 7 / 8 / 9 / 10 / 15; W0,b=0 only for shift0,1 otherwise | OK, INVALID, INVALID, OK, INVALID, INVALID, INVALID, INVALID | 8 |
| R05 | N mapper 0 P16,C0,CHR RAM shifts 0 / 6 / 7 / 8 / 15 | INVALID, INVALID, OK, INVALID, INVALID | 5 |
| R06 | Q CHR NV shifts 0 / 1 / 7 / 15 | OK, INVALID, INVALID, INVALID | 4 |
| R07 | Q with C8 plus CHR RAM shift7; N mapper 1 P32,C8 with CHR RAM shift7 | all INVALID | 2 |
| R08 | N m=0 / 2 / 3 / 7 supported geometry respectively B00-01/B20-01/B30-01/B70-01, W8; same four with V8,b1 (explicit 4*2) | all INVALID | 8 |
| I01 | I mapper 1 C8,P256,b0 / P256,b1 / P512,b0 / P512,b1 | all OK; implicit PRG RAM 8 / 8 / 32 / 32 KiB | 4 |
| I02 | I mapper 4 P32,C8,b0 / b1 | all OK; implicit PRG RAM 8 KiB | 2 |
| I03 | I m=0 / 2 / 3 / 7 supported geometry respectively B00-01/B20-01/B30-01/B70-01, battery1 | all INVALID | 4 |
| E01 | B actual spans 0 / 1 / 15 / 16 / 16399 / 16400 / 24591 / 24592 / 24593 | INVALID, INVALID, INVALID, INVALID, INVALID, INVALID, INVALID, OK, INVALID | 9 |
| E02 | I(0,16,8,0,1) spans 16 / 527 / 528 / 16911 / 16912 / 25103 / 25104 / 25105 | INVALID, INVALID, INVALID, INVALID, INVALID, INVALID, OK, INVALID | 8 |
| E03 | B with trainer flag but no inserted trainer; trainer image with trainer flag cleared | all INVALID | 2 |
| E04 | N mapper 1 P32,C=R,W=V=0,trainer1; actual exact-1 / exact / exact+1 | INVALID, OK, INVALID | 3 |
| E05 | N mapper 1 P32,C8,W8,V8,b1,trainer1 exact | OK | 1 |
| X01 | N mapper 0 P16,C8, trainer1, PRG exponent56+CHR exponent52; identical header actual span shortened512 | OK, INVALID | 2 |
| X02 | N mapper 1 P512,C8,W0,V32,b1; same C16; both trainer1 | OK, INVALID | 2 |
| X03 | N mapper 4 sub4,P32,C=R,W0,V8,b1,trainer1; same sub5 | OK, INVALID | 2 |
| X04 | N mapper 3 P16,C8,b1 with exact payload / payload-1; unknown config with bad magic | INVALID, INVALID, UNSUPPORTED | 3 |

### Partition accountability

Identification/magic/short reads and both format-selector refusals: H01–H03. Console/four-screen/mapper-high/reserved header fields: H04–H09. Linear low/high count and exponent multiplier/large/overflow branches, zero sizes and mixed encodings: S01–S09. Every supported board row and immediate unsupported mapper/submapper/size neighbors: B00–B50. RAM absent/present/too-small/too-large, mixed V+N total power-of-two and maximum, battery consistency, CHR ROM-versus-RAM-versus-NVRAM, MMC1 512 KiB/CHR restrictions: B12–B13/B41–B43/R01–R08. iNES implied RAM at 256/512 KiB and MMC3 battery split: I01–I03. Exact/truncated/trailing payload, trainer addition/offsets and interactions: E/X. Records, configuration precedence, full real near/exact/over-limit spans: A. Board-policy rejection occurs before payload-extent admission in this pin; a matching INVALID status is public classification evidence, not a claim that every internal branch was hit.

Unreachable encodings are explicit exclusions, not omitted tests: a four-bit RAM shift cannot exceed 15; an eight-bit exponent byte has exponent at most 63, so exponent>=size_t-width cannot be represented on the selected 64-bit profile, while multiplier overflow is representable and covered by ff. Linear counts are bounded to 12 bits. After board admission, accepted PRG<=4 MiB/CHR<=256 KiB/RAM<=32 KiB make size_t addition overflow unreachable on this selected 64-bit profile; over-limit public admission remains A05. 32-bit execution is unqualified. No requirement to accept representable but out-of-profile cartridges is inferred from NES documentation. If execution/source review finds another relevant partition, add a justified deterministic row within these bounds and re-review coverage; if it cannot be classified, keep CORE-03 pending and report the exact gap instead of silently declaring completeness.

## Required refusal observation protocol

For each refusal, use public libfuturo declarations only. On unloaded instances, valid result metadata is loaded0/extent 0/configNULL and positive advance remains INVALID with untouched A/V; copy-media follows the unloaded profile result. For NULL/bad result records assert only their documented untouched writable bytes; valid result records describe the old session. Never require every output record to be unchanged.

For loaded pairs, verify the fixture identity against `nesturbator_save_oracle.h`; use nonempty 8192-byte media. Before the attempted load, save full copied media and its copied identity/extent/generation, active load metadata, public profile metadata and last successful frame/ticks; set equal pending input on both. Immediately after refusal and **before any continuation**, compare all 8192 media bytes, identity **contents**, extent, generation and canaries with the before image and control. Compare valid load metadata, profile fields, caller bytes/records/string spans, and live allocation pointer ownership/set and balance. Avoid memcmp over C struct padding or immutable string pointer addresses. Observe no allocator calls only for documented adapter preflight paths (A invalid/config/over-limit); parser refusal may use balanced temporary allocations.

Then advance subject/control three times, first consuming the already pending mask and then setting the two subsequent masks. Compare all defined run-result fields including sampled input, actual/cumulative frames, tick units/validity/cumulative ticks, stop reason, video/audio formats/extents/counts; compare every produced A/V byte/sample, padding/tails and full copied media after each frame. Require actual_units1 and valid complete output. A failure reports case ID, history and field/offset. This establishes finite public observations, never opaque-state equality or crash containment. Only the known executable prior fixture runs; an accepted arbitrary candidate is immediately destroyed without advance.

## Allocation classes (D-06)

IDs F01–F21 are respectively: B00-01, B00-03, H04-03, the B00-03 shape with trainer1; B20-03, B20-06, B30-06, B70-03; B12-01, B12-02, B12-05, B12-08, mapper 1 P512,C=R,W32,V0,b0, B12-09, E05-01, E04 exact; B41-01, B41-02, B41-03, B40-08, X03 accepted. These cover image-only, CHR-RAM tail, trainer-created 8 KiB work span, volatile/NV/split RAM, trainer+RAM and maximum board geometry. Add no guest execution of these classification images.

For each class, first successful public candidate load records allocation count N, requested sizes, pointer ownership and result metadata. Inject RESOURCE at every ordinal 1..N, once unloaded and once against the loaded battery pair; run the refusal protocol, then destroy and require empty live set, allocations==frees, no unknown/duplicate free. On refusal compare live pointers as a set against pre-load ownership; temporary alloc/free is allowed. Success baselines are separate from failures and reclaim old candidates exactly once. N=0 is failed evidence; N>32 is a bound failure. The inspected one-allocation layout is source evidence, not a pre-run observed result.

## Separate executable positives and calibration

- P01: unchanged known executable MMC1 save fixture loaded via NULL configuration, 3 frames, original full-byte save oracle; identical explicit-default run as independent peer. P02: existing known executable NROM session remains required through its existing CTest/literal A/V oracle. No mutated classification payload is executed.
- P03: create two battery sessions with the same 3-frame history, pending nonzero input and nonzero media generation. Replace each with a fresh unchanged battery fixture, release/change the caller's content copy, verify new load metadata, reset frame/tick validity/history and pending input with zero-work metadata, media initialized to all zero/generation0, then first 3 matched frames and full media. Use a separately fresh reference to establish reset, not old-session equality. P04: retain existing JAM/refused-reload/successful-reload regression unchanged.
- P05: a separately declared known-executable trainer variant inserts exactly 512 bytes after the unchanged MMC1 fixture header, sets only its trainer flag, and retains every original PRG/program/vector/CHR byte in order. Trainer byte i is `(17*i+3) mod256`. Immediately after load, all 8192 media bytes must be zero except offsets 4096..4607, which equal the trainer; generation0. Advance exactly 3 frames and require the original save-byte/generation progression plus unchanged trainer region and remaining zero bytes. This positive verifies trainer-to-RAM and PRG payload offsets without advancing arbitrary classification mutations. Maximum6 frames per known positive instance remains sufficient; no new trial loop.
- C01: select H01-01 but deliberately set its literal expected status to OK; the ordinary `check_case_status` comparison must exit1 with `load_corpus: status_mismatch case=H01-01 expected=0 actual=1`. Ordinary H01-01 passes.
- C02: same selected refusal and normal battery pair; after refusal and before the immediate media observation, deliberately advance **only the subject** one known executable guest frame. The ordinary preservation comparator must exit1 with `load_corpus: preservation_mismatch case=H01-01 field=media_bytes` (first changed byte offset also recorded). Do not edit expected bytes or introduce unconditional failure. The ordinary pair passes. Wrapper requires normal exit0 first, then each intended exit1/diagnostic, rejecting signal/timeout/unrelated errors.

## Evidence and closure

`--manifest` emits recipe revision, every expanded ID/literal expected status, generator overrides, actual extent, classification-only flag and assigned observation histories; identity is SHA-256 of this canonical manifest plus generated case content digests. `--all`, `--allocations`, `--positives`, `--wrong-status`, `--diverge-state` are test-only CLI modes. Markers include pin, revision, actual executed/expected counts, full preservation/three-frame/media assertions and result, printed only after cleanup. Preserve all previous required tests and relocated save/restart. The installed route samples A04 unknown config, H01-01, B50 mapper 5, E02 exact-1, A05 exact/over and one F allocation refusal plus P03 replacement through installed public targets; it does not rerun the full corpus.

Parser instrumentation must be established by a separate **test-only** exact-pin static target including its CPU object, with compile-command evidence for every core translation unit, especially cartridge.c, plus both libfuturo implementation units and this consumer. Both `-fsanitize=address,undefined` and `-fno-omit-frame-pointer` are required for these test units; final test executable links the sanitizer runtimes. The normal installed libfuturo/core archives and downstream link remain free of these requirements, verified separately. If verified-pin isolated compilation genuinely cannot be implemented within authorized sources/toolchain, record the concrete failing evidence and parser instrumentation as unestablished; never promote functional passes to parser memory-safety proof, mark a missing required check passed, or switch the pin. No upstream files/workflows change.

Final evidence records exact source/core/build/toolchain identity, corpus manifest/digests, observed bounds/allocation positions, instrumentation scope/actual flags, commands and per-route elapsed cost. Unknown/missing/skipped/cancelled cases fail closed. CORE-03 changes status only after actual passing corpus/preservation/calibration and verifier reconciliation. No hosted/hardware/upstream/sibling/publication/fuzz action or later-phase refresh occurs under these plans.
