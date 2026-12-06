---
phase: 08-ubuntu-window-picker-audio-feasibility
plans: ["08-11", "08-12"]
reviewer: independent
review_verdict: PASS
---

# Phase 8 Plans 08-11 and 08-12 Independent Check

**Verdict: PASS.** The plans cover the private diagnosis path and the dependent, diagnosis-bound repair/native acceptance sequence. Plan 08-11 is Wave 2 after 08-10; Plan 08-12 is Wave 3 after 08-11. Both plans pass GSD frontmatter and structure validation.

The access grant is limited to the intended administrator, original VM, and `SSM-SessionManagerRunShell` document. The plan verifies permission-set assignments and an encrypted transcript sink before any update or shell. It preserves the existing DCV tunnel and owner-only session controls, retains the exact shell grant only while Phase 8 is active, and removes it at phase close. No public ingress, `ssm:SendCommand`, SSH, second target, or false native-completion claim is included.

Plan 08-12 consumes only the sanitized 08-11 diagnosis, reviews and binds the exact repair operation, and requires the real Ubuntu X11/DCV window, picker/event-loop, A78/DMG audio, degradation, and cleanup evidence before selecting SDL. All generated verification targets have standalone `[UNVALIDATABLE: ...]` markers; the roadmap reflects attempt 5's actual result and both new plans.

No AWS, SSM, guest, IAM, SSH, or GUI operation was performed as part of planning or review.
