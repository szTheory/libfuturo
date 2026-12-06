# Phase 8: Ubuntu Window, Picker, and Audio Feasibility — Pattern Map

**Mapped:** 2026-11-21  
**Product files planned:** 0  
**Conditional preflight analogs found:** 1 partial  

## File Classification

No product source, build, test, or dependency files are planned while the accepted Ubuntu desktop target is inaccessible. The phase context and research already record the access blocker and exact resume trigger.

| Conditional item | Role | Data Flow | Closest Analog | Match Quality |
|---|---|---|---|---|
| One-off target availability preflight, only if the current access finding needs rechecking | utility / environment probe | request-response | `scripts/check-muhtari-api8.sh` | partial: target triple and tool preflight only |

## Pattern Assignments

### One-off target availability preflight (conditional; no new helper proposed)

**Analog:** `scripts/check-muhtari-api8.sh`

The existing tracked script fails closed on unsupported host/architecture and checks required tools before beginning its build route (`scripts/check-muhtari-api8.sh:31-84`):

```bash
OS_NAME="$(uname -s)"
ARCH_NAME="$(uname -m)"
require_command() {
  if ! command -v "$1" >/dev/null 2>&1; then
    printf 'error: required build/check tool is unavailable: %s\n' "$1" >&2
    exit 2
  fi
}

case "$OS_NAME/$ARCH_NAME" in
  Darwin/arm64)
    require_command xcrun
    if ! C_COMPILER_PATH="$(xcrun --find clang)" ||
       [[ -z "$C_COMPILER_PATH" ]]; then
      printf '%s\n' 'error: xcrun could not select the macOS Clang compiler' >&2
      exit 2
    fi
    if ! SDK_PATH="$(xcrun --show-sdk-path)" || [[ -z "$SDK_PATH" ]]; then
      printf '%s\n' 'error: xcrun could not select the macOS SDK' >&2
      exit 2
    fi
    if ! LIPO_PATH="$(xcrun --find lipo)" || [[ -z "$LIPO_PATH" ]]; then
      printf '%s\n' 'error: xcrun could not select lipo for native target verification' >&2
      exit 2
    fi
    HASH_MODE=shasum
    HASH_TOOL=shasum
    ;;
  Linux/x86_64)
    C_COMPILER_REQUESTED="${CC:-cc}"
    if [[ "$C_COMPILER_REQUESTED" == *[[:space:]]* ]]; then
      printf 'error: CC must name one Linux C compiler executable: %s\n' \
        "$C_COMPILER_REQUESTED" >&2
      exit 2
    fi
    require_command "$C_COMPILER_REQUESTED"
    C_COMPILER_PATH="$(command -v "$C_COMPILER_REQUESTED")"
    require_command readelf
    READELF_PATH="$(command -v readelf)"
    HASH_MODE=sha256sum
    HASH_TOOL=sha256sum
    ;;
  *)
    printf 'error: API 8 profile supports only Darwin/arm64 and Linux/x86_64; found %s/%s\n' \
      "$OS_NAME" "$ARCH_NAME" >&2
    exit 2
    ;;
esac
```

This is only a pattern for a cheap, read-only target identity/tool availability check. It does not establish that an Ubuntu VM desktop is running, that compositor/display, session D-Bus and portal backend are reachable, or that an audio route exists. The present context already records the shared host as Darwin arm64 without an accessible target session, so this analog does not justify adding or running another helper now.

## Shared Patterns

- Preserve the current stop until the exact resume trigger is met: an isolated Ubuntu 24.04 x86_64 VM desktop with interactive compositor/display, session D-Bus and portal backend, and an audio stream route.
- No container, Xvfb, browser, or headless evidence can satisfy the desktop acceptance route.
- Keep SDL 3.4.20 conditional; do not add a dependency or choose a backend before the native paths are observed.

## No Analog Found

| Capability | Role | Data Flow | Reason |
|---|---|---|---|
| Ubuntu desktop window/fullscreen, real picker/event-loop, and audio-stream feasibility evidence | environment qualification / evidence | event-driven and request-response | No tracked source helper or evidence schema covers an interactive Ubuntu desktop session. The API 8 script only identifies a local OS/architecture and checks build tools; it cannot prove desktop services or qualify a future evidence report. |

No new evidence filename is assigned: the existing phase context and research already preserve this target-access blocker and resume condition. Decide any future report/probe shape only after the required VM session is available and the phase can exercise the accepted paths.

## Metadata

**Analog search scope:** `scripts/`; current macOS Player Phase 8 context, research, and workstream roadmap  
**Tracked code analogs inspected:** `scripts/check-muhtari-api8.sh`  
**Pattern extraction date:** 2026-11-21
