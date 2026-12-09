---
phase: 7
milestone: v1.6
name: CGB MBC1 Battery Save and Restart
source: maintainer-approved rolling-progress recommendation, recorded in the v1.6 milestone context
---

# Phase 7 Context: CGB MBC1 Battery Save and Restart

## Goal

Qualify host-owned battery save and fresh-process restore for one generated native-CGB MBC1 cartridge through LibFuturo's public source and relocated installed consumers, without changing existing behavior or overstating the result.

## Locked decisions

- **D-01 — Exact tuple:** Select only native CGB mode with `$143=$80`, cartridge type `$147=$03`, ROM-size `$148=$00` (32 KiB), RAM-size `$149=$02` (8 KiB), battery present, and no RTC or rumble. Reject unsupported neighbors and compatibility-mode battery media before replacing a live guest.
- **D-02 — Save identity:** Use `gabbaboy-cgb-mbc1-battery-v1`, distinct from DMG MBC1 and CGB MBC5. Raise the CGB behavior revision from 2 to 3. Keep the public API/ABI and existing host-owned save envelope.
- **D-03 — Independent fixture and oracle:** Add a separate generated native-CGB MBC1 fixture and independent full-span save oracle. Do not turn the existing DMG fixture into CGB evidence or derive expected values from `lf_copy_media`.
- **D-04 — Persistence ownership:** The consumer owns record validation, filesystem operations, durable acknowledgment, and replacement. Restore the full exact media span in a fresh process before positive guest advance; keep snapshots and stronger durability out of scope.
- **D-05 — Consumer boundary:** Pass source-built and relocated-installed consumers, with per-process checkout/build/staging denial for the installed route. Bind evidence to exact source, pinned core, fixture/oracle, install, consumers, and local macOS arm64 target.
- **D-06 — Compatibility:** Preserve DMG MBC1/MBC5, CGB ROM-only/MBC5 and compatibility playback, optional/default-off behavior, API 7/default-off, and Muhtari API 8 routes. No dependency, CI-topology, API, ABI, or upstream-core changes.
- **D-07 — Evidence limit:** GabbaBoy v0.3.0's MBC1 evidence is DMG-scoped. Qualification is only for this generated native-CGB software fixture; it does not imply retail-game behavior, general CGB MBC1 support, or hardware accuracy.
- **D-08 — Efficient verification:** Check fixture header/checksum/extent and compile the changed consumer before the longer canonical run; run expensive native checks in the background. Diagnose the first failing stage before retrying a scoped route.

## Stop condition

If the exact pinned core refuses or fails the selected native-CGB fixture, preserve the evidence and stop this route before broadening the accepted tuple, changing the dependency, or adding a new claim. Any such change needs a new evidence-backed recommendation.

## References

- [Milestone context](../milestones/v1.6-MILESTONE-CONTEXT.md)
- [Requirements](../REQUIREMENTS.md)
- [Roadmap](../ROADMAP.md)
- [Pinned-source research](../research/v1.6-cgb-mbc1-battery/SUMMARY.md)
