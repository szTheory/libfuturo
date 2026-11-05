# Focused Native Mute Evidence

## Run

- Result: 5/5 passed, 0 failed, 0 skipped.
- Build: Debug, macOS arm64; source was this worktree's `tests/installed-macos-host`.
- Command: `ctest --test-dir build/quick-261104-mjg-host -R '^(host_audio|host_timing|native_window_smoke|native_open_retry|native_lifecycle)$' --parallel 1 --verbose --output-on-failure --no-tests=error`.
- CTest/JUnit details: [final-native.log](final-native.log), [final-native.junit.xml](final-native.junit.xml).

| Test | Result | Required evidence |
| --- | --- | --- |
| `host_audio` | Passed | Muted manual output was silent; unmuted source reached stable output after two 801-frame transition blocks and remained exact. Duplicate mute, buffer retirement, and stop postconditions passed. |
| `host_timing` | Passed | Pre-open mute and active unmute were applied on the owner queue. Three advances produced PCM while muted; two produced PCM after unmute; deadlines 1–4 remained scheduled. Shutdown stayed muted, and a post-stop unmute was ignored. |
| `native_window_smoke` | Passed | Production window/pixels and live output evidence passed; its supervisor confirmed cleanup and removed its scratch directory. |
| `native_open_retry` | Passed | Panel, CLI, and scheduler retry journeys passed. The wrapper required all three mute preference markers and waited for each attributable app process to exit before emitting its aggregate result. |
| `native_lifecycle` | Passed | Advance-close, advance-quit, and load-error-close drained the owner and destroyed each instance once. |

The two-block restore transition is the observed result of this manual-rendering run, not an AVFAudio latency guarantee. The test accepts a shorter transition and requires stable, exact source samples within three 801-frame blocks.

## Input identities

| Input | SHA-256 |
| --- | --- |
| `build/quick-261104-mjg-prefix/lib/libmuhtari.a` | `2327f9d28ab6de5c811d882cc1f31f0165bb101c5d821b617bb9923a4f7aa076` |
| `build/quick-261104-mjg-prefix/lib/liblibfuturo.a` | `8fbd77c50e22e4fef1fc65d8c6539be7d6c8adeb96c365e9318f71db28e2d995` |
| `build/quick-261104-mjg-prefix/lib/libnesturbator.a` | `c969aa9a674ade782b40dd21810007768a745d34bcda4441946f9536cf00545a` |
| `build/quick-261104-mjg-diagnostic.a78` | `783bcf1c6dd15433451c4d05f03bf8b7cd4d1923fb24cc50ee80548a5a904256` |

No hosted CI, full canonical route, release route, physical-speaker audibility, or spoken VoiceOver result was tested or claimed.
