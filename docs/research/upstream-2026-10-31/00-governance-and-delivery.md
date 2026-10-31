# Upstream research: specification, adoption and delivery

Date: 2026-10-31. Research and recommendations only; no accepted scope, implementation, compatibility guarantee or platform qualification. Other reports in this directory cover product, contract, candidate cores, presentation, persistence and verification.

## Relevant ecosystem lessons

**Observed:** CLAP's public plugin declaration records initialization failure cleanup, lifecycle preconditions, method thread categories, borrowed processing-pointer lifetime, extension ownership, and unsupported extension results alongside operations. Its thread-check extension distinguishes serialized processing from functions that permit concurrent calls. These are useful examples of making integration obligations inspectable; they do not prove an emulator should run inside an audio callback. [Plugin declaration](https://github.com/free-audio/clap/blob/main/include/clap/plugin.h), [thread-check contract](https://github.com/free-audio/clap/blob/main/include/clap/ext/thread-check.h).

**Recommendation:** For every proposed libfuturo operation, document valid state, allowed caller, inputs and bounds, ownership/lifetime, work/progress, observable effects, error postconditions, and teardown obligations. Put an executable example and a meaningful conformance case next to each consequential rule. Avoid designing signatures first and leaving the contract implicit. A small C declaration can still carry a large set of obligations.

**Observed:** OpenXR publishes specification sources, headers/registry, loader/validation components and a separate conformance suite. Its API has explicit extension discovery and enablement. This illustrates that a specification, validation layer, loader and conformance suite are distinct responsibilities; copying this ecosystem's full organizational structure would be excessive here. [OpenXR registry](https://registry.khronos.org/OpenXR/), [extension discovery and enablement](https://registry.khronos.org/OpenXR/specs/1.1/html/xrspec.html#extensions).

**Recommendation:** Keep initial libfuturo deliverables in one repository with clear directories. Avoid separate registries, extension governance bodies or package releases until actual adopters need them. Keep native-contract conformance separate from adapter consistency and actual host qualification. A reference implementation is an example of the rules, not their sole definition.

**Observed:** BCP 14 clarifies the special meaning of uppercase requirement keywords when a specification adopts them; ordinary normative prose can also be binding. [RFC 8174](https://www.rfc-editor.org/rfc/rfc8174.html).

**Recommendation:** Use a short normative/informative distinction and consistent requirement language. Define who owes each obligation: core, host or both. Do not turn every suggested implementation technique into MUST. Stable requirement names can connect specification and conformance without creating a separate evidence-management product.

**Observed:** Semantic Versioning requires a declared public API and treats major version zero as development with an unstable public API. It does not by itself define emulator behavior, binary layout or snapshot compatibility. [Semantic Versioning](https://semver.org/).

**Recommendation:** Use an experimental status and explicit compatibility dimensions. Package version, source API, native ABI, machine behavior, snapshot encoding, persistent-media format and input recording need distinguishable identity. This need not mean seven independently released packages or arbitrarily complicated negotiation. Breaking experimental changes still need a migration note and updated examples/tests.

**Observed:** CMake supports installed exported targets, package discovery and relocatable configurations. Its guide specifically explains why build-tree include paths cannot simply be exported to consumers. [Importing and exporting guide](https://cmake.org/cmake/help/latest/guide/importing-exporting/index.html).

**Recommendation:** If the selected core/native toolchain favors CMake, use its conventional installed target mechanism, then build a tiny downstream consumer from a relocated staging prefix without source-tree includes or implicit transitive dependencies. Test the supported consumer workflow rather than inventing a custom package manager. No exact CMake/compiler version is selected by this research; current documentation may describe features beyond the eventual baseline.

## Decision matrix

| Decision | Recommended starting position | Cost / strongest alternative | Evidence that would change it |
|---|---|---|---|
| Repository boundaries | One repository for spec, SDK, conformance and focused references | Coupled development; splitting permits independent ownership/cadence | A real separate release or ownership need |
| Specification authority | Normative rules with core/host responsibilities; examples informative | Initial writing cost; headers-only is faster initially | An obligation is genuinely inferable without ambiguity and survives independent adoption |
| Public stability | Experimental source contract; explicitly bounded guarantees | Early adopters must track changes; stable plugin ABI reduces rebuild coupling | Contrasting cores and host embeddings plus independent binary consumer evidence |
| Extension process | Few typed capabilities, precise unsupported behavior, provisional status for experiments | Less immediate flexibility than arbitrary extension dictionaries | Multiple implementations need the same extension and fallback |
| Packaging | Conventional install/export route matching chosen toolchain | More work than source-only inclusion | First adopter demonstrably needs only an embeddable header/source distribution |
| Success proof | Real external-style consumer plus synthetic faults and meaningful negative controls | More work than an in-tree demo | A different check catches the same distinct packaging/contract failure more cheaply |
| Cross-project boundary | Publicly reproducible libfuturo examples; consumer-specific tasks remain with their project | Less immediate integration into intended consumer | Explicit authorization and a named downstream integration milestone |

## Failure scenarios worth retaining

- A demo compiles only because it inherits the repository's private includes, dependency flags or working directory. A relocated installed-consumer build detects that failure.
- A host and reference core agree on an undocumented quirk. A second implementation or independently authored consumer exposes it; comparing two wrappers over one core does not.
- An optional capability becomes necessary for ordinary baseline play. Either promote it with explicit requirements or describe the narrower baseline honestly.
- A version check succeeds while content/options/state identity differs. Compatibility decisions must use the identity relevant to the operation.
- A conformance test silently skips an unavailable required path and the aggregate reports success. Gate calibration must distinguish unsupported from unexpectedly unrun.
- Documentation keeps a stale recommendation after a prototype invalidates it. Update project-owned decisions and the rolling roadmap at meaningful evidence changes; avoid copying the whole research dossier into active plans.

## Questions to carry into GSD, in dependency order

1. What must the first integrator be able to do to call the milestone useful: reproducible headless execution, visible local play, or both embeddings?
2. Who is the first independent adopter, and what installation workflow do they need?
3. Is any independently replaceable binary-core requirement real now, or may first consumers rebuild together?
4. Which candidate unknown could invalidate this sequence, and which smallest prototype settles it?

## Limits and stopping point

This is source/document research, not execution or an adoption study. Sources were accessed on the date above; branch and latest-document links are mutable. No runtime, compiler, package or release is qualified. Recommendations are architectural judgments drawn from the sources and this project's stated intent. The strongest counterargument is that an integration interface earns credibility through working code, so the project must stop writing infrastructure documents once the next useful experiment is clear. Additional ecosystem analogies add little until a selected core and host expose actual constraints.
