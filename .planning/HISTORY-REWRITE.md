# Repository history rewrite (2026-12-10)

Before the first public release (`v0.1.0`), the full commit history was rewritten to remove personal data:

- Local home paths (`/Users/<name>`) became `$HOME`.
- The maintainer's given name in prose became "the maintainer".
- A lowercase account name in captured output became "user".
- Committed binary build artifacts (static libraries and executables under `.planning/.../evidence/`) had embedded build paths replaced with an equal-length placeholder, so their internal offsets stayed valid.

**Consequence:** commit hashes recorded in phase evidence, summaries, and audits written before 2026-12-10 no longer resolve. Treat those hashes as historical references, not verifiable identities; verify current claims against the tree and current CI evidence instead.

The pre-rewrite repository is preserved locally as a Git bundle outside the working tree. That bundle still contains the removed personal data and must never be committed or published. The final rewrite pass's old-to-new commit map is in the local clone at `.git/filter-repo/commit-map`.

The only published tag is `v0.1.0`. OpenGSD milestone tags stay local; the public repository carries one repo-wide SemVer tag series.
