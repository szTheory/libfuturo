# Phase 8 plan retirement record

**Recorded:** 2026-12-03

**Reason:** The one-send scopes in Plans 08-02 and 08-03 have each been consumed and ended with a blocked SSM result. OpenGSD deliberately does not count `status: blocked` summaries as completed dependencies, so leaving those spent execution plans live made the reviewed recovery plans 08-04–08-06 permanently not-ready and risked presenting an already-consumed operation as executable work.

The two plan files now carry OpenGSD's machine-readable `status: superseded` retirement marker. This is planning metadata only: it does not change either blocked outcome or imply that native feasibility passed. Their summaries and attempt evidence remain unchanged. The new sequence starts with Plan 08-04's offline validator, continues with Plan 08-05's zero-send, read-only delivery diagnosis, and reaches Plan 08-06 only for a conditional operation review and separate explicit approval.

## Preserved historical record

The following summary and evidence files were hashed before changing only the two retired plans' status metadata. They are not part of this retirement edit and remain the immutable attempt record:

| Historical record | SHA-256 |
| --- | --- |
| `08-02-SUMMARY.md` | `8d4b8d9dda71d1e69ec1490edbcf2451283b9a3923e4dc3e4cc7aa0cf71cef1a` |
| `08-03-SUMMARY.md` | `39b384e91ef89ab5e9f518c866dfb9801ace37172a947c19e243522175ac9355` |
| `evidence/desktop-feasibility.json` | `2040ded31f602861da2286df6cc38f3fb23d621b37095983512078c8ad0a1f6a` |
| `evidence/desktop-feasibility-replacement.json` | `cb3e241c57152b3f5f7b3de53664a692b226dd9f7cc6c6a8d795fd6f3918b7fb` |
| `evidence/desktop-feasibility-replacement-attempt-2.json` | `fdd16eb8ead779c3d5cc634a3b479d4f5735bcdf3096dd8a65ffb2149293930c` |
| `evidence/desktop-feasibility-replacement-attempt-3.json` | `9c3bf461f26573ede372ba727d52c6ce3dc06fd67a5a17c8f67bc05531b97433` |

## Active plan graph

| Plan | Wave | Dependency | Boundary |
| --- | ---: | --- | --- |
| 08-04 | 1 | none | Offline validator and fixtures only |
| 08-05 | 2 | 08-04 | Existing-permission reads only; zero sends |
| 08-06 | 3 | 08-05 | Prepare and independently review one conditional operation; a separate explicit approval is still required before any send |

No AWS, SSM, guest, or GUI operation is authorized by this graph repair.
