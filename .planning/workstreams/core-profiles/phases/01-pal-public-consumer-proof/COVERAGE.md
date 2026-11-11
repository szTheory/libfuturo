# API Coverage — Muhtari v0.12.0 C API

> Full coverage by default. Opt-outs are explicit and scoped to PAL's accepted capability boundary.

| capability | decision | reason |
|---|---|---|
| create and destroy a selected core instance | INTEGRATE | PAL must be created with its selected profile identity; shared adapter lifecycle remains in use. |
| query version and build identity | INTEGRATE | PAL metadata and evidence bind the exact released core/build. |
| query native core information | INTEGRATE | Validate and expose PAL geometry, cadence, and audio format. |
| load generated A78 media | INTEGRATE | PAL load must select the PAL region through the existing consumer API. |
| set and query input | INTEGRATE | Existing public input path is preserved for the loaded profile. |
| advance frames and retrieve video/audio | INTEGRATE | Complete PAL frame and bounded cadence output are the phase's core behavior. |
| query battery metadata and retrieve battery data | OPT-OUT | PAL battery-save behavior is outside the accepted phase contract; `LF_CAP_IN_MEMORY_MEDIA_COPY` is unsupported and NTSC-identity copy/import calls return `LF_UNSUPPORTED`; NTSC behavior remains unchanged. |
| query snapshot size and save snapshot state | OPT-OUT | PAL snapshot discovery and save/read operations remain unsupported; the existing NTSC route stays intact. |
| restore snapshot state | OPT-OUT | PAL restore is unsupported and must refuse before guest or caller-buffer mutation. |
