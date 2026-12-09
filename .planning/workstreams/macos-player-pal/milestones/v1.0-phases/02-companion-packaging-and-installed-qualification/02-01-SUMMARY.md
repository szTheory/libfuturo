# Plan 02-01 Summary — PAL Product Identity and Boundary

## Result

The API 8 host keeps the logical CMake target `libfuturo_pal_player` and builds it into `LibFuturo PAL.app`; both its product-facing `CFBundleName` and embedded executable name are `LibFuturo PAL`, with bundle ID `org.libfuturo.player.pal`. The API 7 target, `libfuturo_player.app` path, display name, executable, and identity stay unchanged, and the installed-host CMake project rejects a package/profile mismatch.

The PAL boundary checker verifies the product name, identifier, executable, PAL compile profile, all four required notice files, a content-free bundle inventory, and a valid signature over the completed bundle. Its calibrated controls rejected seven bundle mutations, including an API 7 ID on the PAL app, a missing notice, injected content, and test-only contamination; five unsupported argument probes also passed. `product_app_supervisor --profile pal` checks the PAL identity and terminates the exact app instance. API 7 remains the supervisor default.

The launch test exposed that CMake's `POST_BUILD` signing happened before CMake copied notice resources. The app then failed Launch Services as corrupt. Signing now runs from a target that depends on the completed bundle, after resources are in place. `codesign --verify --deep --strict` and the PAL launch test pass with the final notices sealed.

## Verification

- Python syntax, both player scripts' shell syntax, PAL documentation, and API 7 documentation passed.
- PAL configure passed from the existing pinned API 8 cache with fetch disabled; the generated diagnostic was 16,512 bytes with the expected digest.
- PAL bundle boundary CTest passed; its verbose run reported `mutations=7`, `arguments=5`, and cleanup confirmed.
- PAL product launch smoke passed 1/1 outside the restricted sandbox. Its sandboxed attempt failed at Launch Services before app assertions; the successful supported-context rerun launched and terminated the exact PAL app instance.
- After review found the missing bundle-basename assertion, the PAL output name was aligned with the required `LibFuturo PAL.app`; the logical target remains `libfuturo_pal_player`, and the embedded executable is `LibFuturo PAL`. The boundary checker and launch supervisor now assert the exact path.
- The corrected moved-prefix PAL suite passed 9/9, including bundle boundary and Launch Services smoke; API 7 regression checks passed 7/7 after the shared supervisor change. The standalone API 8 CMake project configured and built `sign_libfuturo_pal_player` successfully at the required app path.

No Git command, commit, application install, hosted CI run, or canonical API 8 source-qualification route was used. The local evidence still comes from the existing cached package and does not establish canonical source identity.
