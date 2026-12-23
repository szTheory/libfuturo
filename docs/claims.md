# Claims and limits

Maintainers with private-repository access can [enable OpenGSD
planning](private-planning.md). A normal public clone can build and run the
verification gates as-is.

The API is experimental. Source declarations may change; no stable binary or
plugin ABI is promised. `synthetic-v1` defines its own behavior and in-memory
media identity; it does not establish compatibility with real cores, durable
save formats, or machine snapshots.

The selected real-core profiles, limits, and measured public-consumer behavior
are in the [Nesturbator profile
guide](nesturbator-profile.md) and the [Muhtari profile
guide](muhtari-profile.md). The shared experimental source contract is in
[contract.md](contract.md). The [seam and fixture provenance
record](nesturbator-seams.md) names the exact source pin and project-authored
generated-cartridge recipe. The real consumer loads that NROM, samples input,
advances complete frames, and checks literal RGB24 and silent PCM output
through the public C boundary. Its failure modes test refused loads, bounded
output, and the terminal JAM state.

The Muhtari consumers load project-authored diagnostics and verify selected
NTSC and PAL profiles, raw INDEX8 output, PCM, cadence, refused-load
continuation and profile-specific limits. The detailed [Muhtari profile
guide](muhtari-profile.md) records exact pins, measured scope and unsupported
operations. The public [`muhtari_host`
example](../examples/muhtari/main.c) uses the same declared profile metadata
and host-owned buffers. It does not apply a palette or claim battery recovery.

The optional [GabbaBoy DMG profile guide](gabbaboy-profile.md) records the
exact v0.5.0 source pin, generated ROM provenance, frame/input behavior,
indexed shade output and interleaved stereo limits. Its source and relocated
installed consumers check the same independent fixture oracle. The selected
route is local macOS arm64 only; it does not claim CGB, hardware accuracy,
battery persistence, snapshots, or broad retail-game compatibility.

The local route also verifies game-save restoration across fresh processes,
recovery from a controlled pre-rename write failure, and the same journey from
a relocated SDK/core installation. This does not establish OS-crash or
power-loss durability. The Muhtari base-package check also proves that a
default-off installed consumer needs no Muhtari artifacts or link dependency.
No other target or hardware accuracy is qualified.

The native and Linux browser GitHub Actions workflows are configured for pull
requests, pushes to `main`, manual dispatch, and merge-queue checks. See [CI
activation](ci-activation.md) for workflow details and the recorded hosted
results. A local pass or workflow definition alone does not establish a hosted
pass or required branch protection.
