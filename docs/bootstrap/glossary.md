# Core vocabulary

Working terminology for project discussion. Refine it explicitly when defining the normative contract; do not invent a second name for an established concept without a practical reason.

| Term | Meaning and consequence |
|---|---|
| Specification | Written obligations, including lifecycle, failure, ownership and timing. A header or reference implementation alone does not fully describe them. |
| API | Operations and data available to callers. A source API can evolve independently of the binary layout used to call it. |
| ABI | Binary calling/layout rules: symbols, calling convention, alignment, sizes and structure evolution. A C declaration is not a portable binary between all compilers, CPUs and OSes. |
| SDK | The small declarations, tools, examples and documentation needed to implement/use the contract. Helpers should earn their runtime cost. |
| Conformance | Tests that an implementation satisfies declared obligations in the tested profile. Passing is not proof of all hardware accuracy or platform support. |
| Core | The emulated machine implementation. It can expose several adapters without duplicating machine behavior. |
| Synthetic conformance core | A deliberately small test implementation that produces prescribed machine-like outputs and controlled failures to exercise the core/host contract. It does not emulate a console or establish that a real core integrates correctly. |
| Host/frontend | Software that supplies the execution environment, devices, scheduling and presentation for a core. A player adds end-user session experience. |
| Adapter/binding | An adapter translates interfaces; a binding makes an interface usable in a language/runtime. Neither should invent unsupported capabilities. |
| Plugin/wire protocol | Independently loaded code versus messages exchanged across a boundary. Native pointers are not a portable process/network protocol. |
| Machine instance | One owned live machine. A handle alone does not prove independence, thread safety or isolation. |
| Guest time | Progress in emulated machine units. Host elapsed time and real display/audio presentation time are different clocks. |
| Frame/field | An interval of emulated video output. One API call, one video frame and one physical display refresh need not coincide; interlaced fields require explicit meaning. |
| Reentrancy/thread safety | Reentrancy concerns overlapping calls before a prior call returns. Thread safety concerns allowed concurrent operations. Same-instance and independent-instance guarantees differ. |
| Logical input | Buttons/axes/events supplied to a machine at defined sample points. Physical device discovery/mapping is host work. |
| Borrowed output | A view whose storage is owned elsewhere and expires at a defined point. Its length, format, stride and invalidation must be explicit. |
| Persistent game save | Game-written media such as SRAM, EEPROM, flash or memory-card data. Its format and compatibility are separate from emulator snapshots. |
| Snapshot/save state | Captured machine continuation state. Core/build/content/options/state-format identity may constrain restore; byte portability does not imply cross-core compatibility. |
| Durable revision | Host-managed committed progress with a recovery/identity policy. A core dirty marker or byte capture is not proof of disk durability or synchronization. |
| Rewind/run-ahead/rollback | Respectively revisiting prior state, speculative execution to reduce perceived latency, and restoring/replaying a timeline after correction. Each needs explicit snapshot/input/external-effect semantics. |
| Determinism/accuracy | Repeatability under declared inputs/conditions versus fidelity to the original machine. Shared faulty implementations can agree deterministically. |
| Throughput/latency/pacing | Work per time, delay from input to output, and regularity of presentation. High average frames/s proves neither low input latency nor smooth pacing. |
| Wasm/WASI/browser | An executable format, a family of host-interface standards, and a runtime environment with device/lifecycle constraints. Compilation or a WASI CLI run does not qualify a browser player. |
| Capability/qualified support | A declaration that an operation exists versus observed behavior on a named core/host/build/target profile. Keep advertised, implemented, tested and supported distinct. |
| Machine fact/profile/hypothesis | Observed machine data, versioned game-specific interpretation and a model/tool's uncertain inference. Preserve source, units, time boundary and confidence. |

Normative compatibility must specify its dimension: source API, binary ABI, machine behavior, state encoding, persistent media, recording format, package or actual host/device journey.
