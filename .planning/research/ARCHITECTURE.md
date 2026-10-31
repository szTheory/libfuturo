# Architecture research

Researched 2026-10-31; synthesis of completed evidence, with no implementation claim.

```text
Separate installed consumer / headless host
             |
  public libfuturo semantic contract + C binding
             |
     +-------+-------------------+
     |                           |
Synthetic conformance core    Thin nesturbator adapter
(known patterns/faults)            |
                         Canonical NES implementation

Host-owned storage <--- explicit persistent game-media copies
Conformance harness ---> same public boundaries and deliberate violations
```

The host owns output storage/consumption, scheduling, durable file operations and effective machine settings. The core owns machine behavior and declares supported units/capabilities. No native device or UI API belongs in the baseline contract. Callers obey native pointer/lifetime preconditions; status/length checks are not a memory sandbox.

Start with serialized calls per instance and truthful frame-granular progress. Bound input/output/work and define error postconditions. Keep software output as the initial profile. Permit adapter-private bounded capture without public reentry during advancement. Conformance, actual core integration, package consumption and hardware accuracy are distinct claims.

Develop one useful public consumer path with synthetic output early, integrate the real adapter while semantics remain experimental, then exercise real game-save restart and calibrated faults through installed artifacts. Avoid a long documentation-only foundation or a synthetic-only milestone. Actual phase grouping follows requirements and the selected project structure mode.

Sources: [contract/runtime findings](../../docs/research/upstream-2026-10-31/02-contract-and-runtime.md), [owned-core adapter sequence](../../docs/research/upstream-2026-10-31/11-owned-core-sequence.md), [assurance evidence](../../docs/research/upstream-2026-10-31/06-assurance-and-dependencies.md). Exact API/layout/toolchain and runtime costs remain phase work.
