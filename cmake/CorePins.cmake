# Pinned upstream core identities for Cogmaster and Genewhip. Data only: plain
# set() lines, no logic. cmake/CheckCorePins.cmake validates and compares them.
#
# Pin data itself is not fingerprinted. Enabled profiles fingerprint the exact
# release container, extracted library, qualification and notices they consume.
# Phases 24 and 26 fetch, verify and link these cores. Bump a pin with scripts/verify-core-pins-online.sh
# and the steps in docs/core-pins.md, updating this file, the receipt and the
# notice digests together.
#
# "Archive" means the macOS arm64 release archive each adapter will link.

# Cogmaster (szTheory/cogmaster), release page. When enabled, the real install
# carries the exact extracted static archive, release receipt and three
# byte-pinned notices. The archive hash binds the installed derivative as well
# as the ZIP digest binding its upstream container. Cogmaster acquisition and
# its full runtime tuple are included in the build identity.
#   https://github.com/szTheory/cogmaster/releases/tag/v0.22.0
# Not a pre-release. Tag is lightweight. Values verified 2026-12-15.
set(LF_COGMASTER_TAG "v0.22.0")
set(LF_COGMASTER_COMMIT "7a5bb696a76ed99ac884d094f76f92f6e4f2cd96")
set(LF_COGMASTER_ARCHIVE_NAME "cogmaster-library-macos-arm64.zip")
set(LF_COGMASTER_ARCHIVE_SIZE "146692")
set(LF_COGMASTER_ARCHIVE_SHA256
  "4ece1fe0075836b71c959ab405a2037282e7d086c47df2630db0ffbfca876b0c")
set(LF_COGMASTER_LIBRARY_SHA256
  "85923f8659e761db8bc2d42d96ead5a3373eddd00c566cab005c3a27ef96c16d")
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
set(LF_GENEWHIP_LIBRARY_SHA256
  "256bf043641195600c174f9f0f1e4792a7170e67d4c8c345544e6af7db6d4dbf")
set(LF_GENEWHIP_CHECKSUMS_SHA256
  "db7c5a580c963f13e1d3142d43286fd25b0c0bb189f04eb6d2efc3c65d0612cb")
# Genewhip publishes its own qualification asset; LibFuturo preserves its bytes
# and authors no replacement receipt. The extracted static-library digest is
# pinned because that exact derivative is linked and shipped.
set(LF_GENEWHIP_QUALIFICATION_NAME
  "genewhip-0.4.0-sdk-diagnostic-darwin-arm64.tar.gz.qualification.json")
set(LF_GENEWHIP_QUALIFICATION_SHA256
  "312ac6a5f8e2d86ea9b65242a9a923d79278211827a6ded655da07c250bbfde4")
# GW_API_VERSION in include/genewhip/genewhip.h and api_version in the archive metadata.json.
set(LF_GENEWHIP_API_VERSION "6")

# Shipped notice texts. The first five files are stored byte-for-byte as the
# pinned upstream archives shipped them; the PROVENANCE-NOTE is LibFuturo-authored,
# so its digest binds its content and editing it means updating this pin on purpose.
set(LF_COGMASTER_LICENSE_SHA256
  "7fab3464f2469a1510eb082b2c7de713aa0bcd4219e8ccca223313ce2857fdfe")
set(LF_COGMASTER_THIRD_PARTY_NOTICES_SHA256
  "576fb261d7670e888add7ad036a692ab65ff0c70aab88d7d7feb06c87843b1cc")
set(LF_COGMASTER_PROVENANCE_NOTE_SHA256
  "f642e3e8ad4852f286d3352ff08e5a866d00e52139615c743553311afd81393c")
set(LF_GENEWHIP_LICENSE_SHA256
  "b8e36e8389389d6bd3e76b1253cde60220aab9b2539b49e86f210a8a25a57139")
set(LF_GENEWHIP_SINGLESTEPTESTS_LICENSE_SHA256
  "9b9e332ee11019f131e945d40e20ab0c48b52921754dc03fe62cc85b579e6c61")
set(LF_GENEWHIP_YMFM_NOTICE_SHA256
  "10d443941f2ed0397beeab140c0f8acd2303f932168d74456982403aba85c4b1")

# Core Wave 2 macOS arm64 source pins. The release tag can differ from the
# native CMake project version (twentysixhundo).
set(LF_TWENTYSIXHUNDO_TAG "v0.8.0-preview.1")
set(LF_TWENTYSIXHUNDO_COMMIT "e7e0a34e666864ff7b904fda1752562ba1dacd98")
set(LF_TWENTYSIXHUNDO_SOURCE_SHA256
  "8c079be0396262e68b35923670d83af060a110e4b0032fc7810bbdd46fce3468")
set(LF_TWENTYSIXHUNDO_VERSION "0.3.0")
set(LF_TWENTYSIXHUNDO_VERSIONS "api=1,snapshot=4")
set(LF_TWENTYSIXHUNDO_LICENSE "Apache-2.0")

set(LF_COLECOLOCO_TAG "v0.6.0-preview.1")
set(LF_COLECOLOCO_COMMIT "4b836b4029601d013a03caefb1a65b8e88407781")
set(LF_COLECOLOCO_SOURCE_SHA256
  "0af008ab26e773f028960791887dadee66127df1af2cfabe912231f33a567101")
set(LF_COLECOLOCO_VERSION "0.6.0")
set(LF_COLECOLOCO_VERSIONS "behavior=3,state=1")
set(LF_COLECOLOCO_LICENSE "Apache-2.0,zlib")
