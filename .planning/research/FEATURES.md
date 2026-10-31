# Feature research

Researched 2026-10-31. This distills the completed research against the accepted native headless direction. [REQUIREMENTS.md](../REQUIREMENTS.md) and [ROADMAP.md](../ROADMAP.md) now own the approved scope and phase commitments; this feature landscape remains research rationale.

## Initial capability groups

| Category | Initial adopter outcome | Cost / relevant limit |
|---|---|---|
| Contract and SDK | Implement from explicit lifecycle, time, ownership, limits and failure rules; compile against a small public C surface | Normative docs, declarations, examples and conformance must evolve together |
| Execution and I/O | Load content/configuration, supply logical input, advance bounded guest work, consume described software video/audio and close | First NES profile is frame-granular; no invented sub-frame precision or wall-time deadline |
| Persistent game saves | Copy game-written media into host storage, reopen in a fresh process, restore exact compatible bytes and observe progress | Save identity/size, write failure and acknowledgment need explicit behavior; this is not a snapshot |
| Synthetic conformance | Run prescribed normal/error/boundary cases and see deliberate violations detected | Synthetic success establishes only its exercised rules |
| Real integration | Run the same public host route against a pinned nesturbator adapter and owned generated cartridge | Real-core acceptance cannot be replaced by a stand-in or private sibling checkout |
| Installed adoption and automation | Build/run outside source-tree includes; use canonical local/CI commands with calibrated required status | Packaging, source/artifact identity and missing/failed proof must remain observable |

## Later candidates

Muhtari as a contrasting real core, thin native playable host, actual browser consumer, stronger independent adoption, optional safe snapshots, compatibility routes and specialized tools. Promote each through its own explicit outcome and prerequisites. They are not hidden initial obligations.

## Anti-features and failure patterns

- Treating synthetic CI success as real-core integration.
- Combining snapshots, guest saves and host durable commits into one ambiguous save operation.
- Freezing a universal ABI, time quantum, graphics backend or concurrency guarantee before real consumers support it.
- Requiring user-run UAT for engineering checks the agent can execute, or creating recurring CI gates with no distinct failure class.
- Optimizing CI by dropping proof, loading stale artifacts or broadening permissions.

## Dependencies and evidence

An installed synthetic consumer can establish the public seam early; a real adapter and generated save-capable fixture must follow before completion. Real save restart needs an actual host storage path and fresh processes. Snapshot/replay/speculative features have separate prerequisites and remain deferred.

Sources: [product/milestone research](../../docs/research/upstream-2026-10-31/01-product-and-milestone.md), [progress research](../../docs/research/upstream-2026-10-31/05-progress-replay-and-tools.md), [owned-core evidence](../../docs/research/upstream-2026-10-31/11-owned-core-sequence.md), [standing workflow policy](../WORKFLOW.md).
