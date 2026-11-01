# libfuturo

libfuturo is an experimental C interface for integrating console emulator cores
with hosts. Its current source-tree proof runs a public C host against both the
deterministic `synthetic-v1` profile and the pinned Nesturbator real-core
profile. The synthetic profile is a conformance fixture; it does not emulate
console hardware or qualify hardware accuracy.

## Try the local consumer

From the repository root, run [`./scripts/check.sh`](scripts/check.sh). It
configures and builds the selected local macOS arm64 profile, then executes the
required CTest suite, including generated-NROM real-session and failure checks.
See [developer instructions](docs/development.md) for prerequisites, output
locations, required modes, and evidence limits.

The C example is [`examples/synthetic/main.c`](examples/synthetic/main.c). It
uses the public SDK header at
[`include/libfuturo/libfuturo.h`](include/libfuturo/libfuturo.h). The synthetic
profile rules, formats, ownership, errors, and literal session are in
[`docs/synthetic-profile.md`](docs/synthetic-profile.md).

## Compatibility and evidence

The API is experimental. Source declarations may change; no stable binary or
plugin ABI is promised. `synthetic-v1` defines its own behavior and in-memory
media identity; it does not establish compatibility with real cores, durable
save formats, or machine snapshots.

The selected real-core profile, limits, and measured public-consumer behavior
are in [`docs/nesturbator-profile.md`](docs/nesturbator-profile.md). The
[`seam and fixture provenance record`](docs/nesturbator-seams.md) names the
exact source pin and project-authored generated-cartridge recipe. The real
consumer loads that NROM, samples input, advances complete frames, and checks
literal RGB24 and silent PCM output through the public C boundary. Its failure
modes test refused loads, bounded output, and the terminal JAM state.

The local route also verifies game-save restoration across fresh processes,
recovery from a controlled pre-rename write failure, and the same journey from
a relocated SDK/core installation. This does not establish OS-crash or
power-loss durability. No other target or hardware accuracy is qualified.

The GitHub Actions workflow remains manual-only and gated by a repository
variable. The previously approved hosted run covered the Phase 1 source
candidate; no hosted dispatch has been made for the current real-session
profile. See [CI activation](docs/ci-activation.md) for that historical run's
source SHA, runner identity, test results, and cost policy.
