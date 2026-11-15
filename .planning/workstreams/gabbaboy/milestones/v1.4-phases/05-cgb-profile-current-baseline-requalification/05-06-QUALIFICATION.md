post_edit_source_worktree_fingerprint=sha256:3fe6e2011c69f8d9607b8d6e2be1e1b3b390dc1a9d36c3d743bba1a68c0fa893
prior_canonical_fingerprint=sha256:71796c58ab76ed082b8118a2acc19d14950ed7ce2c3b615cb7ac13b4625f28a7
checkcontract_status=passed
diff_check_status=passed
canonical_route_rerun=no

Targeted command outcomes:

- `cmake -DLIBFUTURO_SOURCE_DIR="$PWD" -P cmake/CheckContract.cmake` — exited 0; contract traceability checks passed, including the full Markdown link and evidence-file existence.
- `git diff --check -- docs/support/gabbaboy-cgb-v1.md cmake/CheckContract.cmake` — exited 0 with no whitespace errors.
- Scoped fingerprint helper — exited 0 and produced the post-edit digest recorded above.

The scoped fingerprint changed only because the static link assertion in
`cmake/CheckContract.cmake` changed after the successful Plan 05-05 route. The
qualification target was added to version control without changing its contents.
The full qualification route was not run on this post-edit fingerprint; D-09 is
spent. No canonical or relocation route was run for this closure.

## Later User-Authorized Requalification

On 2026-11-15 the maintainer authorized one fix-and-requalification after a
separate preflight exposed a missing MBC5 consumer header in source commit
`6b9643b801e06933a1cf9a67e1512bbcdd08d435`. The retained failure showed that
the relocated consumer source included `gabbaboy_mbc5_fixture.h` but the old
staging loop did not copy it. The current checked-in runner stages both MBC5
consumer headers and verifies their presence before configuring the consumer.

The current runner passed its focused host preflight:

- `sh tests/installed-consumer/relocate-gabbaboy.sh --preflight-mbc5` — source
  consumer object built; installed MBC5 media and fresh-process save/restore
  tests passed; checkout/build access was denied to the relocated process.
- `./scripts/check.sh` — exit 0 on macOS arm64; CTest 67/67 and required
  evidence 80/80 passed, including source and relocated-installed CGB and MBC5
  consumers. The installed GabbaBoy route passed 19/19 tests.

Both canonical GabbaBoy route reports bind to source commit
`bf24b7c9511c3f966093d5d014b4d464c02d46c0` and fingerprint
`sha256:3fe6e2011c69f8d9607b8d6e2be1e1b3b390dc1a9d36c3d743bba1a68c0fa893`.
The source report SHA-256 is
`d07a466de09622bb7b3cbb7da34d4f23f8a39251efb99e0d1699d9822a2c1519`; the
installed report SHA-256 is
`eb2f48c0e5789834ff7b8736237b2d67fef1a9a6aaeaede8b4e9505cd5cf9fd7`.
The detailed reports are retained under `build/check/` for this local run.

The current source/installed reports supersede the earlier “no route rerun”
statement above. The prior failed attempt remains historical and is tied to
its older source fingerprint. No checkout or build permissions were changed.

## Milestone Audit Follow-up

The integration audit noted that the public support link still selected the
older `05-05-QUALIFICATION.md` report. The support page and static contract now
target this addendum, which records the latest passing source and installed
reports above. The focused `cmake -DLIBFUTURO_SOURCE_DIR="$PWD" -P
cmake/CheckContract.cmake` and scoped whitespace check passed after that edit.
The route remains bound to fingerprint
`sha256:3fe6e2011c69f8d9607b8d6e2be1e1b3b390dc1a9d36c3d743bba1a68c0fa893`;
the later documentation/contract-only input fingerprint is recorded separately
below and has not received another native route.

post_link_change_source_worktree_fingerprint=sha256:c68833ce417edbfff8d7bc1112aaa27fa22a7426eb12323bfbdcb04fa1511879
post_link_change_checkcontract_status=passed
post_link_change_diff_check_status=passed
full_route_rerun_after_link_change=no
