# GitHub Actions CI configuration

## FuturoPlayer release checks

Electron is the active desktop client. The **native macOS GUI is paused**.
Its AppKit player, replay, audio and PAL checks are available through manual
dispatch of [Native validation](../.github/workflows/native.yml) for a future
revival. They do not run on pull requests, pushes or merge groups and are
not a FuturoPlayer release requirement.

| Workflow | Coverage | Trigger |
|---|---|---|
| [Desktop payload](../.github/workflows/desktop.yml) | Electron unit tests, pinned browser payload, packaging and installed launch checks on macOS, Windows and Linux | Desktop changes on pull requests and main, or manual dispatch |
| [Browser qualification](../.github/workflows/browser.yml) | Linux browser package and consumer checks | Pull requests, main, merge groups and manual dispatch |
| [Muhtari API 8 Linux qualification](../.github/workflows/muhtari-api8-linux.yml) | Linux SDK and installed consumer checks | Pull requests, main, merge groups and manual dispatch |

For desktop publication, use the successful Desktop payload run at the exact
main commit. The release script checks the browser pin, build receipts and
published downloads. The macOS Electron installer remains part of that gate.

The workflows use read-only checkout permissions and disable persisted
credentials. The workflow contract tests verify manual-only native triggers
and recurring browser coverage. A manual native run retains the full
qualification suite and its existing checks. The historical native evidence
below applies only to its recorded source.

## Historical native hosted run

The prior manual activation was a bounded check of an earlier native-only
source candidate. It is retained as historical evidence, not evidence that the
current configuration or browser route ran:

- Repository: [`szTheory/libfuturo`](https://github.com/szTheory/libfuturo);
  public visibility was verified before that run.
- Run: [41255584562](https://github.com/szTheory/libfuturo/actions/runs/41255584562),
  `workflow_dispatch` on `main`; conclusion `success`, with no skipped job or
  required step.
- Source commit: `c11145bb5b4197c5a65ef8cc570f1eededdd7ea4`, the reviewed
  source-only candidate for that earlier native workflow.
- Runner image: `macos-15`, image `20261028.0489.1`, macOS 15.8.2 arm64,
  Apple Clang 17.0.0 (`clang-1700.0.13.5`), CMake/CTest 4.4.4, macOS SDK 15.5.
- `./scripts/check.sh` passed. The job took 18 seconds; CTest reported
  1.02 seconds.

That run covered the native source-tree route on its recorded runner. It did
not qualify browser play, installation or relocation, real-core sessions, or
the current workflow files.
