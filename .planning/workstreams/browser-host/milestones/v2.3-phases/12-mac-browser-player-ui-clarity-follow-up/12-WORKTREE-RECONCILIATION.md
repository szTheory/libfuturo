# Phase 12 Worktree Reconciliation

## Result

The Phase 12 and 12.1 work and the v2.3 audit are reconciled without cleaning or rewriting the shared mixed worktree. No Git staging, commit, reset, checkout, discard, or broad cleanup was run. All four current phase verifiers pass and the nine requirements are satisfied; the audit reports non-blocking technical debt. The milestone is not archived.

## Path-level baseline

Before Phase 12 implementation, the shared worktree had 2,046 modified, untracked, or deleted path entries. The path list is preserved at [pre-phase12-git-status.porcelain](evidence/pre-phase12-git-status.porcelain) (SHA-256 `18b9a4d5e692f548b97f2e4c1e38d76f214bec05080595e9802b72080e2facca`). This is a status snapshot, not a backup of prior file contents. Seven already-dirty UI and harness targets also have pre-Phase 12 hashes in [pre-phase12-target-sha256.txt](evidence/pre-phase12-target-sha256.txt) (SHA-256 `64edc6660e8d623eee9d3d5cba057e7905e4ecc944cfef4ad6f6bb2ad7cbde03`).

The earlier path-level comparison recorded 2,054 entries before adding this reconciliation record and its two post-run manifests: eight new entries, zero missing entries, and no status-code changes among paths present in both snapshots. The pre-Phase 12 baseline and current final inventory now compare directly: 46 added paths, zero removed paths, and no status-code changes across the 2,046 baseline paths. The additions include browser-host phase/audit evidence and concurrent changes in other workstreams; a path-only comparison does not assign hunk ownership. The prior 2,057-line interim snapshot (SHA-256 `7e7745cb8f01257c22310b24e780ef5dabb054599a89d169324954479924ef38`) was superseded by the current full inventory; its count and digest remain documented here, while its individual path rows are no longer retained.

The eight entries were:

- New Phase 12 summary, review, security, and verification artifacts.
- The two preserved pre-Phase 12 evidence manifests listed above.
- `scripts/check-browser-macos-player.sh`, which is part of the Phase 12 route work.
- `.planning/workstreams/macos-player/.verification-ledger.json`, which changed in the shared tree during the same interval; its owner/hunk history is not inferable from the path-only baseline, so it is preserved without modification.

The seven baseline-hashed UI and harness files have new hashes in the post-run manifest. They were already dirty at the baseline, so the initial snapshot cannot separate old and new hunks. Phase 12's intended changes and evidence are documented in [12-01-SUMMARY.md](12-01-SUMMARY.md) and [12-VERIFICATION.md](12-VERIFICATION.md); this report does not claim a hunk-level reconstruction.

The final status snapshot and current hashes for the same seven paths are preserved in [post-audit-git-status.porcelain](evidence/post-audit-git-status.porcelain) (2,092 lines; SHA-256 `dee6cc0640d680d1c88f067780a99d06e8730ef9b213494ff4443a480b52950a`) and [post-audit-target-sha256.txt](evidence/post-audit-target-sha256.txt) (SHA-256 `87ee72ae63976ffd30f1f6443790601ae82142d8f9fb8fa5b948b21cc184b5e1`). These files make the current path set and source identities reviewable. The status snapshot includes itself as an untracked path.

## Ownership and failures

- The protected `scripts/check.sh` changes belong to [GabbaBoy Phase 7](../../../../gabbaboy/phases/07-cgb-mbc1-battery-save-and-restart/07-03-PLAN.md), which owns concurrent CGB MBC1 work in that shared script. Its current SHA-256 is `a30982ecd679285c46b8a3afdaab817cfd255271b00b6d905a73e92a7436f740`. After reviewing the ownership and current contents, the browser-host route contract was reconciled to that digest; the guard itself remains active and was not bypassed. `node --test tests/browser/workflow-contract.test.mjs` now passes 13/13, and the full current local API 7/API 8 route passed API 8's eight scenarios on source tree `f5a7397a7f7f9f53d178013a2f0ea09d2abc593a`.
- The latest native Mac route passed 10/10 on a later tree, `af6ebd4b07c7640c7f90c28cab513d9e38d2b340`. Later source-tree differences were Mac harness/validation changes; the routes remain separate evidence and are not described as a same-tree paired qualification. The four native screenshots are durable under [Phase 11 evidence](../11-mac-browser-player-and-qualification/evidence/11-current-source-mac-player-20261122T211657Z-46833/).
- The full `scripts/check.sh` run failed at `installed_macos_host/product_bundle_boundary` because `tests/installed-macos-host/check-product-boundary.py` found the app bundle lacked `Resources/Notices/LibFuturo/LICENSE`. That gate belongs to the macOS product-bundle boundary; no browser-host change was made to repair it.
- [.planning/WORKFLOW.md](../../../../../WORKFLOW.md) contains the durable verification automation and CI/CD efficiency policy: begin with useful low-cost agent-run checks, use recurring CI only for distinct recurring failures, inspect timings/critical path on each CI run, use `act` only for faithful workflow portions, and label/clean only task-owned Docker resources. A concise 2026-11-22 dated reinforcement records the maintainer's latest automation direction. The file was already modified at the baseline, which did not preserve its prior contents; the path snapshot cannot prove which earlier hunks predated this conversation.
- No task-owned LibFuturo/browser-host/v2.3/Phase12 containers or volumes remained in the Docker inventory. The shared digest-pinned Emscripten image predated this route and was retained. No broad prune or shared-image deletion was run.

## Final disposition

The shared worktree remains mixed and uncommitted across workstreams. No unrelated changes were staged, committed, reverted, reset, or discarded. All four current phase verifiers pass; all nine requirements, nine integration paths, and six local end-to-end flows are complete. Phase 12.1 closes the localized picker issue. Phase 12 Nyquist validation remains draft/not validated, and the audit classifies the milestone as `tech_debt`. The previous full `scripts/check.sh` failure remains with the macOS product-bundle owner; hosted exact-source binding remains pending. The mock-Keychain report does not establish whether an OS dialog appeared or prove system-Keychain isolation. The current audit, next command, and evidence limits are in the [milestone audit](../../../milestones/v2.3-MILESTONE-AUDIT.md) and [browser-host state](../../../STATE.md). Do not archive or clean/reset the shared worktree in this pass; preserve its concurrent work.
