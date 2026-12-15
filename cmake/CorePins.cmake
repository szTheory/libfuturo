# Pinned upstream core identities for Cogmaster and Genewhip. Data only: plain
# set() lines, no logic. cmake/CheckCorePins.cmake validates and compares them.
#
# This file is not part of the build fingerprint on purpose: it is pin data, not
# a core input, and nothing links either core yet. Phases 24 and 26 consume it
# to fetch, verify and link the cores. Bump a pin with scripts/verify-core-pins-online.sh
# and the steps in docs/core-pins.md, updating this file, the receipt and the
# notice digests together.
#
# "Archive" means the macOS arm64 release archive each adapter will link.

# Cogmaster (szTheory/cogmaster), release page:
#   https://github.com/szTheory/cogmaster/releases/tag/v0.22.0
# Not a pre-release. Tag is lightweight. Values verified 2026-12-15.
set(LF_COGMASTER_TAG "v0.22.0")
set(LF_COGMASTER_COMMIT "7a5bb696a76ed99ac884d094f76f92f6e4f2cd96")
set(LF_COGMASTER_ARCHIVE_NAME "cogmaster-library-macos-arm64.zip")
set(LF_COGMASTER_ARCHIVE_SIZE "146692")
set(LF_COGMASTER_ARCHIVE_SHA256
  "4ece1fe0075836b71c959ab405a2037282e7d086c47df2630db0ffbfca876b0c")
set(LF_COGMASTER_CHECKSUMS_SHA256
  "259cc679d66783d7bff4acb33d6b72ab6ba5f1e6d9749dbc72d208c3e73236d9")
# Observed by a runtime probe of cogmaster_get_versions (scripts/cogmaster-version-probe.c).
set(LF_COGMASTER_LIBRARY_VERSION "0.22.0")
set(LF_COGMASTER_API_VERSION "16")
set(LF_COGMASTER_ABI_VERSION "1")
set(LF_COGMASTER_BEHAVIOUR_REVISION "22")
set(LF_COGMASTER_STATE_VERSION "19")

# Genewhip (szTheory/genewhip), release page:
#   https://github.com/szTheory/genewhip/releases/tag/v0.4.0
# Pre-release. Tag is lightweight. Values verified 2026-12-15.
set(LF_GENEWHIP_TAG "v0.4.0")
set(LF_GENEWHIP_COMMIT "089ee7caddb5231df26bae07ba3a0513c9785652")
set(LF_GENEWHIP_ARCHIVE_NAME "genewhip-0.4.0-sdk-diagnostic-darwin-arm64.tar.gz")
set(LF_GENEWHIP_ARCHIVE_SIZE "148471")
set(LF_GENEWHIP_ARCHIVE_SHA256
  "0c82b6fcff7bf2320913b1d9c0af2586775f841a05efa4d82c2eb8d1a7610b9f")
set(LF_GENEWHIP_CHECKSUMS_SHA256
  "db7c5a580c963f13e1d3142d43286fd25b0c0bb189f04eb6d2efc3c65d0612cb")
# Genewhip publishes its own qualification asset; LibFuturo authors no receipt for it.
set(LF_GENEWHIP_QUALIFICATION_NAME
  "genewhip-0.4.0-sdk-diagnostic-darwin-arm64.tar.gz.qualification.json")
set(LF_GENEWHIP_QUALIFICATION_SHA256
  "312ac6a5f8e2d86ea9b65242a9a923d79278211827a6ded655da07c250bbfde4")
# GW_API_VERSION in include/genewhip/genewhip.h and api_version in the archive metadata.json.
set(LF_GENEWHIP_API_VERSION "6")
