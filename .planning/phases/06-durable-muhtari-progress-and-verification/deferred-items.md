# Deferred Items

## Canonical package-mode source copy omits the Muhtari save consumer

- **Found during:** Plan 06-04 canonical verification
- **Evidence:** `./scripts/check.sh` passed 27 of 28 CTests, then `muhtari_package_modes` failed while configuring the enabled relocated consumer. The temporary source copy includes `tests/installed-consumer/CMakeLists.txt` but omits tracked `muhtari_save.c` and `muhtari_save_oracle.h`, which that copied CMake file now requires. The default-off installed Muhtari consumer had already configured, built, and passed before the enabled configure failed.
- **Scope:** This copy list is outside Plan 06-04's caller-migration files and the failure predates this plan's changes. It was left unchanged under the plan executor's scope boundary.
- **Next action:** Update the package-mode source-copy list to include the Muhtari save consumer and oracle, then rerun the canonical check within the active Phase 06 scope.
