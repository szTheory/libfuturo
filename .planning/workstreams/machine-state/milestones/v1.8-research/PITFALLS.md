# Domain Pitfalls: Muhtari API 8 Battery-Backed Fresh-Process Snapshots

**Project:** libfuturo v1.8
**Researched:** 2026-11-08
**Scope:** Muhtari v0.11.1 / `d58f125297c4d63a7a8108112a5eafff6f53a76`, public LibFuturo source and relocated installed consumers, local macOS arm64, orderly A-to-B process restart.
**Confidence:** MEDIUM overall. The exact Muhtari commit and its tests were inspected directly; the GSD provider classifier returned MEDIUM for websearch, cross-checked. Local-code facts are high confidence.

## Critical Pitfalls

### 1. Treating Muhtari's native identity as the complete cross-process identity

**What goes wrong:** API 8 state bytes can be accepted across a route whose LibFuturo/core build or profile is not the one qualified. Muhtari's native 64-byte `MUHTST01` header stores state format, total size, behavior revision, CRC-32, and a SHA-256 machine identity. That identity hashes ROM bytes and effective machine topology/configuration, but the header does not itself carry the Muhtari source commit, API/ABI revision, LibFuturo build ID, or host envelope/profile policy. API 8 separately reports `api=8`, `abi=1`, `behaviour_revision=6`, and `state_format=1`.

**Why it happens:** The native identity is strong enough to catch many content/configuration mismatches, so a host may mistake it for a release/build compatibility receipt. It is not one.

**Prevention:** Keep a LibFuturo envelope around native bytes. Bind and validate its envelope version, exact LibFuturo and Muhtari build IDs, API/ABI/behavior/state-format values, profile, effective configuration/options, and exact loaded-content length/digest before native restore. Query and verify the size-tagged API 8 version record at each actual A/B process entry. Pin the released commit; do not accept a runtime-only “nonzero behavior revision” check as qualification. Keep the host envelope and native parser bounds exact.

**Detection:** Wrong core commit/API/state format, same-length altered content, wrong profile/configuration, and wrong HSC or SaveKey topology must be individually rejected before the native loader runs. Verify receiver continuation and full battery bytes after each refusal.

**Evidence:** [API 8 version fields](https://github.com/szTheory/muhtari/blob/d58f125297c4d63a7a8108112a5eafff6f53a76/include/muhtari.h#L51-L58), [native identity inputs](https://github.com/szTheory/muhtari/blob/d58f125297c4d63a7a8108112a5eafff6f53a76/src/state.c#L174-L220), [native header and load checks](https://github.com/szTheory/muhtari/blob/d58f125297c4d63a7a8108112a5eafff6f53a76/src/state.c#L1241-L1326), current [Muhtari pin](../../../../../cmake/MuhtariProbe.cmake#L1-L20) and [runtime version checks](../../../../../src/muhtari_adapter.c#L179-L205).

### 2. Assuming CRC failure covers malformed or adversarial state

**What goes wrong:** A test that flips one native byte and expects a CRC refusal proves only the checksum path. API 8 uses CRC-32 for the complete native state buffer, not authentication. A changed payload with a recomputed CRC must still be rejected if its fields are invalid; a re-checksummed identity change must be rejected as a state mismatch.

**Why it happens:** Ordinary corruption changes both payload and CRC, so a test can pass without exercising semantic validation, identity validation, or refusal atomicity.

**Prevention:** Preserve the upstream test distinction in the LibFuturo consumer: test bad checksum, re-checksummed malformed header, re-checksummed out-of-range state field, re-checksummed wrong identity, exact-size truncation/extension, and wrong-content/profile/build. Check every failure's public status and prove the receiver is byte-for-byte or literal-continuation equivalent to a pre-call baseline. CRC/SHA checks are integrity checks, not authentication.

**Detection:** Make the negative control deliberately corrupt a valid expected field while recomputing CRC; the consumer must fail if the bad candidate is accidentally accepted. Run a separate wrong-oracle control so an incorrect expected replay cannot silently pass.

**Evidence:** Muhtari's [native validation-before-apply path](https://github.com/szTheory/muhtari/blob/d58f125297c4d63a7a8108112a5eafff6f53a76/src/state.c#L1295-L1326) and [re-checksummed refusal cases with full-state before/after comparison](https://github.com/szTheory/muhtari/blob/d58f125297c4d63a7a8108112a5eafff6f53a76/tests/core/test_state.c#L129-L139) and [test vectors](https://github.com/szTheory/muhtari/blob/d58f125297c4d63a7a8108112a5eafff6f53a76/tests/core/test_state.c#L1645-L1757).

### 3. Losing battery or SaveKey transaction state at the restore boundary

**What goes wrong:** The host-selected save R3 can be confused with restored guest media R2, or the replay can omit an in-flight SaveKey page write and therefore produce the wrong next media bytes. For the selected HSC-plus-SaveKey topology, battery media is one 34,816-byte span: HSC bytes first (2,048), then SaveKey EEPROM bytes (32,768). HSC writes update changed bytes immediately. SaveKey programs a 64-byte page only when its busy interval expires; the native snapshot includes both battery bytes and pending SaveKey state/timing. Restore compares the full prior and restored battery spans and increments the receiver's generation exactly once if bytes differ; identical bytes leave it unchanged. The LibFuturo media import currently performs a direct copy and does not bump generation.

**Why it happens:** `guest_generation` is an instance-local core token. It is neither the host save acknowledgment nor an A-to-B revision number. Also, a SaveKey write can be pending even while the exported battery bytes still show the older page.

**Prevention:** Define R2/R3 by exact complete-span bytes and record whether the snapshot contains a pending SaveKey operation. In B, load exact content/configuration, validate and import R3 before any positive guest advance, then restore the checkpoint. Keep the host-selected R3 file and acknowledgment unchanged across restore and refusal; only an explicit commit with exact reopen/readback may advance them. Compare B's generation only with B's own captured baseline and expected profile delta.

**Detection:** Assert the HSC/SaveKey split and complete media span, exact R3 immediately after import, exact R2 after restore, unchanged host file/acknowledgment, B-local generation change-once/identical-unchanged behavior, and literal post-restore guest replay that reaches the expected R3 bytes. Include a SaveKey page-boundary/in-flight-write case if the chosen fixture depends on it.

**Evidence:** [battery topology resolution](https://github.com/szTheory/muhtari/blob/d58f125297c4d63a7a8108112a5eafff6f53a76/src/instance.c#L264-L286), [HSC byte writes](https://github.com/szTheory/muhtari/blob/d58f125297c4d63a7a8108112a5eafff6f53a76/src/cart.c#L1201-L1207), [SaveKey delayed page publication](https://github.com/szTheory/muhtari/blob/d58f125297c4d63a7a8108112a5eafff6f53a76/src/ports.c#L371-L392), [battery restore generation behavior and pending transaction coverage](https://github.com/szTheory/muhtari/blob/d58f125297c4d63a7a8108112a5eafff6f53a76/tests/core/test_state.c#L1940-L1979) and [cross-instance replay](https://github.com/szTheory/muhtari/blob/d58f125297c4d63a7a8108112a5eafff6f53a76/tests/core/test_state.c#L2012-L2144), plus local [battery import precondition/copy](../../../../../src/muhtari_adapter.c#L592-L621).

### 4. Claiming crash durability from an orderly restart test

**What goes wrong:** A passing A/B route is described as safe after a crash, power loss, forced termination, or uncertain rename/readback. The approved boundary is only: Process A successfully writes and closes the host checkpoint, exits orderly, and a fresh Process B reopens and verifies the bytes before restore.

**Prevention:** Run A and B as distinct OS processes, require A's successful close and orderly exit before B starts, and have B reopen the exact checkpoint and verify its identity/length/digest. State plainly that this does not qualify `fsync`, crash or power-loss durability, abrupt exit, or recovery after uncertain post-rename readback. Keep save replacement's tested pre-rename failure claim separate.

**Detection:** Qualification evidence must show separate process IDs/markers and B's independent reopen. A same-process second instance, in-memory handoff, or replay from A's buffers is not fresh-process evidence.

**Evidence:** The established host contract explicitly limits its prior fresh-process claims to orderly close/exit and assigns checkpoint I/O to the host ([contract](../../../../../docs/contract.md#lc-snapshot-03), lines 192–196 and 221–225). The v1.7 archive explicitly defers crash/abrupt-exit durability ([requirements](../v1.7-REQUIREMENTS.md#scope-boundary), Future Requirements and Out of Scope).

## Moderate Pitfalls

### 1. Reusing Nesturbator qualification as Muhtari evidence

The v1.7 LibFuturo tree still pins Muhtari API 7/source `d5fd241e3f4d701d73867cc2e465c56a6fe6793d`; its adapter validates API plus nonzero behavior revision and has no Muhtari snapshot capture/restore path. The public capability and dispatch currently report Muhtari snapshots unsupported. Existing Nesturbator A/B results cannot qualify Muhtari API 8. Update the exact-source pin and version/state-format checks, implement the Muhtari public route, and require independent source and relocated-installed A/B consumers with distinct artifact identities. Existing seams are [Muhtari unsupported capability](../../../../../src/synthetic.c#L285-L307), [snapshot dispatch](../../../../../src/synthetic.c#L598-L632), [current Muhtari snapshot refusal assertion](../../../../../tests/installed-consumer/muhtari_session.c#L64-L90), and [required route ledger](../../../../../CMakeLists.txt#L882-L899).

### 2. Ignoring native buffer preflight and exact-size rules

Muhtari state size is topology-dependent and must be queried after load. Native load requires `bytes == muhtari_state_size(receiver)`; both truncation and trailing bytes are invalid. Save with short capacity returns before output mutation, while successful save writes the exact required bytes and preserves tail canaries. Preflight capture capacity before writing the outer envelope, test short/exact/oversized caller spans, and verify all declared destination bytes on refusal. Keep spans disjoint from the live instance and API arguments.

**Evidence:** [size/save/load rules](https://github.com/szTheory/muhtari/blob/d58f125297c4d63a7a8108112a5eafff6f53a76/src/state.c#L1249-L1326); [short-buffer and tail-canary tests](https://github.com/szTheory/muhtari/blob/d58f125297c4d63a7a8108112a5eafff6f53a76/tests/core/test_state.c#L1383-L1415) and [truncated/oversized tests](https://github.com/szTheory/muhtari/blob/d58f125297c4d63a7a8108112a5eafff6f53a76/tests/core/test_state.c#L1689-L1695).

### 3. Using a shared runtime result as the only replay oracle

Comparing B only to output captured by A can allow a shared deterministic defect or wrong fixture expectation to pass. Derive literal frame/tick/video/audio and full-span battery expectations independently, then check them through both public-consumer paths. Retain a wrong-expected negative control that must fail the consumer. Existing Muhtari full-span save oracle and Nesturbator snapshot wrong-oracle harnesses are useful patterns, but neither is already a Muhtari snapshot oracle: [Muhtari save oracle](../../../../../tests/installed-consumer/muhtari_save_oracle.h), [Nesturbator source replay controls](../../../../../CMakeLists.txt#L651-L677), [installed battery snapshot controls](../../../../../tests/installed-consumer/CMakeLists.txt#L261-L273).

## Phase-Specific Warnings

| Phase topic | Likely pitfall | Mitigation |
|---|---|---|
| API 8 pin and profile | API 8's appended `state_format` is not checked, or a moving/default source is accepted | Pin exact commit; assert API 8, ABI 1, behavior 6, state format 1 at both processes and bind those plus exact build/profile/config/content in the host envelope |
| Process B ordering | Positive guest work occurs before selected save import; guest frame setup silently invalidates import precondition | Load and verify; import R3; restore snapshot; only then advance guest |
| SaveKey replay | Pending page-write state is mistaken for already committed EEPROM bytes | Include transaction/timing in the checkpoint oracle and check the complete media span before and after replay |
| Refusal coverage | Only bad-CRC input is tested, or a re-checksummed malformed state mutates the receiver | Cover checksum, semantic, identity, length and capability refusals; compare independent continuation, full media, generation and host save state |
| Qualification | Source build passes but installed/relocated consumer uses another library or artifact | Give source and moved installed A/B journeys separate identity-bound results; wrong-oracle controls must fail each route |
| Durability wording | Orderly close/exit is reported as crash or power-loss safety | Limit the claim to successful close, orderly exit, independent reopen and same exact build/profile/content |

## Sources and Confidence

- **Muhtari primary source, exact release:** [v0.11.1 commit `d58f125297c4d63a7a8108112a5eafff6f53a76`](https://github.com/szTheory/muhtari/tree/d58f125297c4d63a7a8108112a5eafff6f53a76); source and test line links above. **Confidence: MEDIUM** per provider classifier; directly inspected pinned source/tests.
- **LibFuturo local source:** v1.7 machine-state adapter, public dispatch, tests, contract, and approved v1.7 requirements cited above. **Confidence: HIGH** for current checked-in behavior; v1.8 implementation behavior remains prospective.
- **Scope limit:** this file recommends prevention and evidence for the selected orderly local macOS arm64 route; it does not claim API 8 has already been integrated or that any v1.8 acceptance test has run.
