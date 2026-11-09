# Focused host tracer identities

- Host: macOS 26.6.2, arm64.
- Pre-change checkout commit: `8d4d7d73a559890704e5fa42e3dbdc2f4b240274`.
- Focused source files were compiled from this checkout with `LF_HOST_SESSION_TESTING=1`; their SHA-256 values are recorded below.
- The consumer linked the installed archives from `build/quick-261104-dyr-prefix`, confirmed under the expected install prefix by `build/quick-261109-ela-host/package-resolution.txt`.
- Generated diagnostic fixture: `build/debug-host-diagnostic.a78`.
- Oracle header: `tests/installed-consumer/muhtari_oracle.h`.

## Source SHA-256

```text
128d54945ff321da50f07c4144340ac58cd5a09844b6ee4c7f4ec9ced735e2c2  tests/installed-macos-host/LFHostSessionTesting.h
d359e66c5a8794b5cc11ca69d7ef460341e049219536d33176dbc2e051b650d8  tests/installed-macos-host/LFHostSession.m
e1fe36a671af2f07939b2525469ad69115effe5a75c7d82f4fd08317357d3be8  tests/installed-macos-host/LFHostTests.m
```

## Inputs SHA-256

```text
3c99780ba39bee6b5a4ede27840e1f61a421a2380daa7982d5dd2e013fe86230  build/quick-261104-dyr-prefix/lib/liblibfuturo.a
13ff8c73658efed47e1f04d5ffb04baf3f3186a0d25990f7aa8c818ab1a6ef0a  build/quick-261104-dyr-prefix/lib/libnesturbator.a
7a8f190a0ca77600dd4d5f38e20260ee7e76df070f92fac3dabd6abc442d54f5  build/quick-261104-dyr-prefix/lib/libmuhtari.a
783bcf1c6dd15433451c4d05f03bf8b7cd4d1923fb24cc50ee80548a5a904256  build/debug-host-diagnostic.a78
40e5cc460a1a6552be7c9fc3f912c3a06b7260c78c52bc2202697afd08f0d50c  tests/installed-consumer/muhtari_oracle.h
```

## Commands and result

- Configure: `cmake -S tests/installed-macos-host -B build/quick-261109-ela-host -DCMAKE_BUILD_TYPE=Debug -DEXPECTED_INSTALL_PREFIX="$PWD/build/quick-261104-dyr-prefix" -DMUHTARI_FIXTURE_PATH="$PWD/build/debug-host-diagnostic.a78" -DMUHTARI_ORACLE_INCLUDE_DIR="$PWD/tests/installed-consumer"` — passed; output is in `configure.log`.
- Build: `cmake --build build/quick-261109-ela-host --target host_tracer` — passed.
- Focused test: `ctest --test-dir build/quick-261109-ela-host -R '^host_tracer$' --output-on-failure --no-tests=error --verbose --output-junit "$PWD/.planning/workstreams/machine-state/quick/261109-ela-close-the-remaining-ajd-host-audio-metad/focused-tracer.junit.xml" --output-log "$PWD/.planning/workstreams/machine-state/quick/261109-ela-close-the-remaining-ajd-host-audio-metad/focused-tracer.log"` — passed 1/1; the new `steady-result-invalid` marker and all existing tracer markers are present.
- Negative control: the temporary test-build-only bypass was scoped to `_timerStarted`, leaving startup refusal checks intact. `steady-guard-bypass.log` records the intended new assertion failure: the malformed steady result was scheduled and published, so the observed counts rose to two advances and two schedules. The bypass was then removed before the final passing build and test.

This direct tracer check proves current host behavior against the retained installed API 7 package. It does not rerun the relocated canonical route, `host_audio`, hosted CI, another profile/platform, or physical audio output.
