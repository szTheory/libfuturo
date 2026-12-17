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
# carries the exact extracted static archive, release receipt and two
# byte-pinned notices. The archive hash binds the installed derivative as well
# as the ZIP digest binding its upstream container. Cogmaster acquisition and
# its full runtime tuple are included in the build identity.
#   https://github.com/szTheory/cogmaster/releases/tag/v0.31.0
# Not a pre-release. Tag is lightweight. Values verified 2026-12-17.
set(LF_COGMASTER_TAG "v0.31.0")
set(LF_COGMASTER_COMMIT "4c744bd956cce682c0b96d853e50c04f3868eec6")
set(LF_COGMASTER_ARCHIVE_NAME "cogmaster-library-macos-arm64.zip")
set(LF_COGMASTER_ARCHIVE_SIZE "148558")
set(LF_COGMASTER_ARCHIVE_SHA256
  "e9436231adbc9e03a2e1b26e44e012fc4686e566b001227d7514c0658074afcc")
set(LF_COGMASTER_LIBRARY_SHA256
  "f79dbe9df15b0e9dc6366f4297177e2e46a435379185da39d9e9a2aefad76822")
set(LF_COGMASTER_CHECKSUMS_SHA256
  "e754a37c17260c8f0f9d0545f26c617431f1164f3c9c81d375f55d399fe5da72")
# Observed by a runtime probe of cogmaster_get_versions (scripts/cogmaster-version-probe.c).
set(LF_COGMASTER_LIBRARY_VERSION "0.31.0")
set(LF_COGMASTER_API_VERSION "19")
set(LF_COGMASTER_ABI_VERSION "1")
set(LF_COGMASTER_BEHAVIOUR_REVISION "22")
set(LF_COGMASTER_STATE_VERSION "19")

# Genewhip (szTheory/genewhip), release page:
#   https://github.com/szTheory/genewhip/releases/tag/v0.6.0
# Pre-release, unsigned. Tag is lightweight. Values verified 2026-12-17.
set(LF_GENEWHIP_TAG "v0.6.0")
set(LF_GENEWHIP_COMMIT "c21102c7f8283e53cc4b035b0763aaeb9fcbfb8e")
set(LF_GENEWHIP_ARCHIVE_NAME "genewhip-0.6.0-sdk-diagnostic-darwin-arm64.tar.gz")
set(LF_GENEWHIP_ARCHIVE_SIZE "166406")
set(LF_GENEWHIP_ARCHIVE_SHA256
  "af19c54cb941db0f5aceba4b1793c45a59853e2f2f1ed10edb3991e2e5f60ea5")
set(LF_GENEWHIP_LIBRARY_SHA256
  "7bc02de4fe7a288a57b49ab75b0be5d8a52e2b8cc805c31de4d9f948c568a0f0")
set(LF_GENEWHIP_CHECKSUMS_SHA256
  "570849c92098878544e9c60e5d679ba2c7b1988da77f5c08fbb35015cedb8b82")
# Genewhip publishes its own qualification asset; LibFuturo preserves its bytes
# and authors no replacement receipt. The extracted static-library digest is
# pinned because that exact derivative is linked and shipped.
set(LF_GENEWHIP_QUALIFICATION_NAME
  "genewhip-0.6.0-sdk-diagnostic-darwin-arm64.tar.gz.qualification.json")
set(LF_GENEWHIP_QUALIFICATION_SHA256
  "55f9e2a567bfd9c67bbee43b765140c6f6ded5af28f73c0c4a0dc1a84267e00e")
# GW_API_VERSION in include/genewhip/genewhip.h and api_version in the archive metadata.json.
set(LF_GENEWHIP_API_VERSION "7")

# Shipped notice texts, stored byte-for-byte as the pinned upstream archives
# shipped them.
set(LF_COGMASTER_LICENSE_SHA256
  "2f6e965941cf31f564d1cf3e05dcd1ef97f2bf311e7332fdeeb001503f7be6d6")
set(LF_COGMASTER_THIRD_PARTY_NOTICES_SHA256
  "576fb261d7670e888add7ad036a692ab65ff0c70aab88d7d7feb06c87843b1cc")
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
