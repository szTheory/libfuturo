cmake_minimum_required(VERSION 3.25)

get_filename_component(_project_root "${CMAKE_CURRENT_LIST_DIR}/.." ABSOLUTE)

function(require_file relative_path description)
  if(NOT EXISTS "${_project_root}/${relative_path}")
    message(FATAL_ERROR
      "contract traceability: ${description} is missing: ${relative_path}")
  endif()
endfunction()

function(require_text relative_path marker description)
  require_file("${relative_path}" "${description}")
  file(READ "${_project_root}/${relative_path}" _content)
  string(FIND "${_content}" "${marker}" _marker_index)
  if(_marker_index EQUAL -1)
    message(FATAL_ERROR
      "contract traceability: ${description} is missing '${marker}' in ${relative_path}")
  endif()
endfunction()

function(require_absent_text relative_path marker description)
  require_file("${relative_path}" "${description}")
  file(READ "${_project_root}/${relative_path}" _content)
  string(FIND "${_content}" "${marker}" _marker_index)
  if(NOT _marker_index EQUAL -1)
    message(FATAL_ERROR
      "contract traceability: ${description} still contains '${marker}'")
  endif()
endfunction()

function(require_row_excludes relative_path row_marker description)
  require_file("${relative_path}" "${description}")
  file(READ "${_project_root}/${relative_path}" _content)
  string(FIND "${_content}" "${row_marker}" _row_start)
  if(_row_start EQUAL -1)
    message(FATAL_ERROR
      "contract traceability: ${description} is missing row '${row_marker}' in ${relative_path}")
  endif()

  string(SUBSTRING "${_content}" ${_row_start} -1 _row_tail)
  string(FIND "${_row_tail}" "\n" _row_end)
  if(_row_end EQUAL -1)
    set(_row "${_row_tail}")
  else()
    string(SUBSTRING "${_row_tail}" 0 ${_row_end} _row)
  endif()

  foreach(_forbidden IN LISTS ARGN)
    string(FIND "${_row}" "${_forbidden}" _forbidden_index)
    if(NOT _forbidden_index EQUAL -1)
      message(FATAL_ERROR
        "contract traceability: ${description} contains obsolete claim '${_forbidden}'")
    endif()
  endforeach()
endfunction()

set(_obligations
  LC-LIFE-01
  LC-OWN-01
  LC-LOAD-01
  LC-INPUT-01
  LC-TIME-01
  LC-LIMIT-01
  LC-ERROR-01
  LC-HOST-01
)

foreach(_path IN ITEMS
    docs/contract.md
    include/libfuturo/libfuturo.h
    docs/synthetic-profile.md
    docs/nesturbator-profile.md
    docs/nesturbator-seams.md
    examples/synthetic/main.c)
  require_file("${_path}" "shared contract reference target")
endforeach()
foreach(_path IN ITEMS
    docs/muhtari-profile.md
    docs/muhtari-snapshot-fixture.md
    examples/muhtari/main.c
    tests/installed-consumer/muhtari_session.c)
  require_file("${_path}" "Muhtari format/cadence reference target")
endforeach()
foreach(_path IN ITEMS
    docs/gabbaboy-profile.md
    docs/support/gabbaboy-cgb-v1.md
    docs/support/gabbaboy-dmg-mbc5-battery.md
    cmake/ExpectGabbaBoyOracleFailure.cmake
    cmake/ExpectGabbaBoyPackage.cmake
    cmake/GabbaBoyConfig.cmake.in
    src/gabbaboy_adapter.c
    tests/gabbaboy_disabled.c
    tests/gabbaboy_cumulative_overflow.c
    tests/installed-consumer/gabbaboy_session.c
    tests/installed-consumer/gabbaboy_fixture.h
    tests/installed-consumer/gabbaboy_oracle.h
    tests/installed-consumer/gabbaboy_mbc5_fixture.h
    tests/installed-consumer/gabbaboy_mbc5_oracle.h
    tests/installed-consumer/gabbaboy_cgb_mbc5_fixture.h
    tests/installed-consumer/gabbaboy_cgb_mbc5_oracle.h
    tests/installed-consumer/gabbaboy_cgb_mbc5_fixture_check.c
    tests/installed-consumer/gabbaboy_disabled.c
    tests/installed-consumer/relocate-gabbaboy.sh)
  require_file("${_path}" "GabbaBoy public-route reference target")
endforeach()
require_text("CMakeLists.txt" "LIBFUTURO_ENABLE_GABBABOY"
  "default-off GabbaBoy build option")
require_text("CMakeLists.txt" "THIRD_PARTY_NOTICES.md"
  "GabbaBoy package license and notice install")
require_text("cmake/libfuturoConfig.cmake.in" "GabbaBoy::core"
  "colocated GabbaBoy package identity")
foreach(_path IN ITEMS
    src/muhtari_adapter.c
    tests/installed-consumer/muhtari_snapshot.c
    tests/installed-consumer/muhtari_snapshot_oracle.h
    tests/installed-consumer/muhtari_snapshot_host.h
    tests/installed-consumer/muhtari_snapshot_faults.h
    tests/installed-consumer/CMakeLists.txt
    tests/installed-consumer/relocate-muhtari-api8.sh
    cmake/ValidateMuhtariApi8Results.cmake
    scripts/check-muhtari-api8.sh)
  require_file("${_path}" "API 8 public-route reference target")
endforeach()

foreach(_obligation IN ITEMS LC-INPUT-01 LC-TIME-01 LC-LIMIT-01 LC-ERROR-01)
  require_text("docs/gabbaboy-profile.md" "${_obligation}"
    "GabbaBoy ${_obligation} profile rule")
endforeach()
require_text("docs/gabbaboy-profile.md" "API / behavior revision | 1 / 4"
  "GabbaBoy DMG behavior revision")
require_text("docs/gabbaboy-profile.md" "MBC5 type `0x1B`"
  "selected DMG MBC5 topology")
foreach(_obligation IN ITEMS
    "gabbaboy-cgb-v1"
    "CGB-CPU-E"
    "gabbaboy-cgb-default"
    "GabbaBoy v0.3.0"
    "native-CGB"
    "DMG-compatibility"
    "red/green/blue"
    "(c << 3) | (c >> 2)"
    "API revision 1 and behavior revision 3"
    "native CGB MBC5 `\$80/\$1B/\$00/\$02`"
    "gabbaboy-cgb-mbc5-battery-v1"
    "native CGB MBC1 `\$80/\$03/\$00/\$02`"
    "gabbaboy-cgb-mbc1-battery-v1"
    "Phase 7 CGB MBC1 qualification record"
    "8 KiB of RAM"
    "profile-level media extent remains"
    "local macOS arm64")
  require_text("docs/gabbaboy-profile.md" "${_obligation}"
    "GabbaBoy CGB guide ${_obligation}")
endforeach()
foreach(_obligation IN ITEMS
    "gabbaboy-cgb-v1"
    "gabbaboy-cgb-default"
    "CGB-CPU-E"
    "a3f3390451f9a893aa47475f15a722ada86daaa6"
    "native-CGB fixture"
    "DMG-compatibility fixture"
    "red, green, blue byte order"
    "(c << 3) | (c >> 2)"
    "battery-backed native-CGB fixtures exercise"
    "Native CGB MBC5 battery persistence"
    "Native CGB MBC1 battery persistence"
    "\$143=\$80"
    "\$147=\$1B"
    "\$148=\$00"
    "\$149=\$02"
    "gabbaboy-cgb-mbc5-battery-v1"
    "\$147=\$03"
    "gabbaboy-cgb-mbc1-battery-v1"
    "exactly 8 KiB of"
    "pre-rename step"
    "650f7d8d7782862ea07db1bcdf0c4c48ca72c096051af3d8ef51f266473d4fc2"
    "fresh process before the first positive advance"
    "caller-owned media span"
    "host owns the complete save record"
    "validates the complete host record before import"
    "before the first positive advance"
    "Guest media generation, host record revision, and durable acknowledgment"
    "pre-rename"
    "crash/power-loss durability guarantee"
    "local macOS arm64"
    "source-built and relocated-installed consumer"
    "Phase 6 qualification passed"
    "does not qualify battery persistence"
    "other mapper or bank geometries"
    "compatibility-mode battery"
    "RTC or rumble"
    "machine snapshots"
    "retail-game compatibility"
    "physical hardware accuracy"
    "perceptual color"
    "browser support"
    "another operating system"
    "hosted qualification"
    "release/tag/publication"
    "API, ABI, or enum changes"
    "dependency pin")
  require_text("docs/support/gabbaboy-cgb-v1.md" "${_obligation}"
    "GabbaBoy CGB support record ${_obligation}")
endforeach()
require_file(
  ".planning/workstreams/gabbaboy/milestones/v1.4-phases/05-cgb-profile-current-baseline-requalification/05-06-QUALIFICATION.md"
  "passing CGB qualification evidence")
require_text("docs/support/gabbaboy-cgb-v1.md"
  "[Phase 5 record](../../.planning/workstreams/gabbaboy/milestones/v1.4-phases/05-cgb-profile-current-baseline-requalification/05-06-QUALIFICATION.md)"
  "historical CGB playback qualification link")
require_file(
  ".planning/workstreams/gabbaboy/milestones/v1.5-phases/06-cgb-mbc5-battery-save-and-restart/06-QUALIFICATION.md"
  "current CGB battery qualification record")
require_text("docs/support/gabbaboy-cgb-v1.md"
  "[Phase 6 qualification record](../../.planning/workstreams/gabbaboy/milestones/v1.5-phases/06-cgb-mbc5-battery-save-and-restart/06-QUALIFICATION.md)"
  "exact CGB battery qualification record link")
require_file(
  ".planning/workstreams/gabbaboy/phases/07-cgb-mbc1-battery-save-and-restart/07-QUALIFICATION.md"
  "Phase 7 CGB MBC1 qualification record")
require_text("docs/support/gabbaboy-cgb-v1.md"
  "[Phase 7 qualification record](../../.planning/workstreams/gabbaboy/phases/07-cgb-mbc1-battery-save-and-restart/07-QUALIFICATION.md)"
  "exact current CGB MBC1 qualification link")
foreach(_obligation IN ITEMS
    "Native CGB MBC1 battery fixture"
    "650f7d8d7782862ea07db1bcdf0c4c48ca72c096051af3d8ef51f266473d4fc2"
    "21e5c926649700dd5e7daa4b27eee3cbbaf6cd918786b9c4deb5dadf5de37a1f"
    "1949dde433d855ace0eb4c3b51f46b024f7c770b20cee77cc623e0ba30729b5b"
    "936e0eee5c72f4e74fef69a0bf7866193f3c1478755e52e6e9dde79f17cc9d9d"
    "literal progress checkpoints 0, 1, 2, and 3"
    "gabbaboy-cgb-mbc1-battery-v1"
    "local macOS arm64")
  require_text("tests/fixtures/gabbaboy/README.md" "${_obligation}"
    "CGB MBC1 fixture provenance ${_obligation}")
endforeach()
foreach(_obligation IN ITEMS
    "DMG ROM-only"
    "MBC1 and MBC5 battery-save"
    "API 7/default-off"
    "Muhtari API 8 NTSC/PAL")
  require_text("docs/support/gabbaboy-cgb-v1.md" "${_obligation}"
    "preserved compatibility route ${_obligation}")
endforeach()
foreach(_obligation IN ITEMS
    "gabbaboy-dmg-mbc5-battery-v1"
    "32 KiB"
    "Apache-2.0"
    "before any positive guest advancement"
    "macOS arm64"
    "pre-rename recovery only"
    "other MBC5 geometries")
  require_text("docs/support/gabbaboy-dmg-mbc5-battery.md" "${_obligation}"
    "GabbaBoy MBC5 support record ${_obligation}")
endforeach()
require_text("tests/installed-consumer/gabbaboy_session.c"
  "lf_gabbaboy_frame_matches_base" "independent GabbaBoy pixel oracle")
require_text("tests/installed-consumer/gabbaboy_session.c"
  "audio_produced_samples" "public GabbaBoy stereo output assertion")
require_text("tests/installed-consumer/relocate-consumer.sh"
  "gabbaboy_cgb_mbc5_fixture.h"
  "installed macOS consumer CGB fixture staging")
require_text("tests/installed-consumer/relocate-consumer.sh"
  "gabbaboy_cgb_mbc5_oracle.h"
  "installed macOS consumer CGB oracle staging")
require_text("tests/gabbaboy_disabled.c" "gabbaboy-dmg-v1"
  "default-off GabbaBoy profile refusal")
require_text("cmake/ExpectGabbaBoyOracleFailure.cmake"
  "gabbaboy_oracle_mismatch: kind="
  "specific GabbaBoy wrong-oracle failure marker")
require_text("cmake/ExpectGabbaBoySaveRestart.cmake"
  "set(save_fixture_command --emit-mbc5-battery-fixture)"
  "MBC5 save fixture command")
require_text("cmake/ExpectGabbaBoySaveRestart.cmake"
  "file(CHMOD \"\${save_scratch_dir}\"\n  PERMISSIONS OWNER_READ OWNER_WRITE OWNER_EXECUTE)"
  "owner-only GabbaBoy save-test scratch directory")
require_text("cmake/ExpectGabbaBoySaveRestart.cmake"
  "file(CHMOD \"\${save_work_dir}\"\n  PERMISSIONS OWNER_READ OWNER_WRITE OWNER_EXECUTE)"
  "owner-only GabbaBoy save-test storage directory")
require_text("tests/installed-consumer/gabbaboy_session.c"
  "--emit-mbc5-battery-fixture" "MBC5 fixture emission command")
require_text("cmake/ExpectGabbaBoyPackage.cmake"
  "gabbaboy_mbc5_fixture.h gabbaboy_mbc5_oracle.h"
  "MBC5 package consumer fixture staging")
file(READ "${_project_root}/CMakeLists.txt" _gabbaboy_cmake_tests)
string(REGEX MATCH
  "gabbaboy_installed_consumer: route=installed tests=([0-9]+) result=pass"
  _gabbaboy_ctest_inventory "${_gabbaboy_cmake_tests}")
set(_gabbaboy_ctest_count "${CMAKE_MATCH_1}")
file(READ
  "${_project_root}/tests/installed-consumer/relocate-gabbaboy.sh"
  _gabbaboy_relocation)
string(REGEX MATCH "printf 'installed_tests=([0-9]+).*report_tmp"
  _gabbaboy_report_inventory
  "${_gabbaboy_relocation}")
set(_gabbaboy_report_count "${CMAKE_MATCH_1}")
file(READ "${_project_root}/scripts/check.sh" _gabbaboy_check)
string(REGEX MATCH
  "gabbaboy_installed_consumer: route=installed tests=([0-9]+) result=pass"
  _gabbaboy_check_inventory "${_gabbaboy_check}")
set(_gabbaboy_check_count "${CMAKE_MATCH_1}")
if(_gabbaboy_ctest_inventory STREQUAL "" OR
    _gabbaboy_report_inventory STREQUAL "" OR
    _gabbaboy_check_inventory STREQUAL "" OR
    NOT _gabbaboy_ctest_count STREQUAL _gabbaboy_report_count OR
    NOT _gabbaboy_ctest_count STREQUAL _gabbaboy_check_count)
  message(FATAL_ERROR
    "contract traceability: installed GabbaBoy test inventory differs across CTest, check.sh, and relocation report")
endif()
foreach(_snapshot_test IN ITEMS
    gabbaboy_installed_snapshot_replay
    gabbaboy_installed_snapshot_capture
    gabbaboy_installed_snapshot_refusals
    gabbaboy_installed_snapshot_oracle_controls
    gabbaboy_installed_snapshot_save_restart
    gabbaboy_installed_snapshot_save_oracle_controls)
  require_text("tests/installed-consumer/CMakeLists.txt"
    "add_test(NAME ${_snapshot_test}"
    "installed snapshot CTest registration ${_snapshot_test}")
  require_text("cmake/ValidateGabbaBoyResults.cmake"
    "${_snapshot_test}"
    "installed snapshot evidence inventory ${_snapshot_test}")
endforeach()
require_text("tests/installed-consumer/relocate-gabbaboy.sh"
  "ExpectGabbaBoySnapshotFailure.cmake"
  "installed snapshot failure supervisor staging")
require_text("tests/installed-consumer/relocate-gabbaboy.sh"
  "ExpectGabbaBoySnapshotSaveRestart.cmake"
  "installed snapshot save-restart supervisor staging")
require_text("tests/installed-consumer/relocate-gabbaboy.sh"
  "checked_paths=checkout,build,staging"
  "three-path installed consumer isolation report")
require_text("cmake/ValidateGabbaBoyResults.cmake"
  "child_read=denied,denied,denied availability=unavailable,unavailable,unavailable"
  "three-path installed consumer isolation validator")
require_text("scripts/check.sh" "-DLIBFUTURO_SOURCE_DIR=$ROOT_DIR"
  "GabbaBoy fixture provenance resolves against the source checkout")
foreach(_route IN ITEMS source installed)
  require_text("cmake/ValidateGabbaBoyResults.cmake"
    "gabbaboy_${_route}_save_envelope_refusals|gabbaboy_source_save_failure_writer:"
    "${_route} failed-save marker is attributed to the envelope/refusal test")
  require_text("cmake/ValidateGabbaBoyResults.cmake"
    "gabbaboy_${_route}_save_envelope_refusals|gabbaboy_source_save_recovery:"
    "${_route} recovery marker is attributed to the envelope/refusal test")
  require_absent_text("cmake/ValidateGabbaBoyResults.cmake"
    "gabbaboy_${_route}_save_restart|gabbaboy_source_save_failure_writer:"
    "${_route} failed-save marker attribution")
  require_absent_text("cmake/ValidateGabbaBoyResults.cmake"
    "gabbaboy_${_route}_save_restart|gabbaboy_source_save_recovery:"
    "${_route} recovery marker attribution")
endforeach()

foreach(_obligation IN LISTS _obligations)
  foreach(_path IN ITEMS
      docs/contract.md
      include/libfuturo/libfuturo.h
      docs/synthetic-profile.md
      docs/nesturbator-profile.md
      examples/synthetic/main.c)
    require_text("${_path}" "${_obligation}" "${_obligation} mapping")
  endforeach()
endforeach()

foreach(_keyword IN ITEMS "RFC 2119" "RFC 8174" MUST "MUST NOT" SHOULD
    "SHOULD NOT" MAY)
  require_text("docs/contract.md" "${_keyword}" "normative keyword definition")
endforeach()

# Keep these focused references tied to existing executable checks. The
# contract file links each obligation to the relevant function or CTest.
require_text("tests/synthetic_boundaries.c" "test_allocator_lifecycle"
  "lifecycle assertion")
require_text("tests/synthetic_session.c" "media output survives destruction"
  "host-owned lifetime assertion")
require_text("tests/synthetic_boundaries.c"
  "test_capability_and_synthetic_load_boundaries" "load transition assertion")
require_text("tests/synthetic_session.c" "valid output and guest-time metadata"
  "input and time assertion")
require_text("tests/synthetic_boundaries.c" "test_work_and_lifetime_boundaries"
  "work limit assertion")
require_text("tests/nesturbator_session.c" "exercise_load_failure_cases"
  "real profile error assertion")
require_text("tests/nesturbator_session.c" "exercise_frame_failures"
  "real profile frame assertion")
require_text("cmake/ExpectNesturbatorSaveRestart.cmake"
  "old-commit-old-ack-fresh-restorer" "durable host save assertion")
require_text("tests/conformance.c" "LC-LOAD-01"
  "load-preservation conformance assertion")
require_text("tests/conformance.c" "LC-TIME-01"
  "guest-time conformance assertion")
require_text("cmake/ExpectConformanceFailure.cmake"
  "unsupported-load-preservation expected=LF_OK observed=LF_INVALID_ARGUMENT"
  "load-preservation negative control")
require_text("cmake/ExpectConformanceFailure.cmake"
  "guest-unit-accounting expected=requested:1,actual:1,cumulative:1"
  "guest-time negative control")
require_text("src/synthetic.c" "LF_CONFORMANCE_VARIANT_CLEAR_ON_UNSUPPORTED_LOAD"
  "private unsupported-load variant")
require_text("src/synthetic.c" "LF_CONFORMANCE_VARIANT_DOUBLE_GUEST_UNITS"
  "private guest-time variant")
require_text("CMakeLists.txt" "add_custom_target(conformance"
  "grouped conformance target")

# INDEX8 and cadence are profile declarations rather than new LC obligations.
# Keep their shared wording tied to the actual profile, example, consumer, and
# the existing profiles' explicit undeclared-cadence assertions.
require_text("docs/contract.md" "LF_VIDEO_INDEX8"
  "raw indexed-byte contract")
require_text("docs/contract.md" "means cadence is undeclared or inapplicable"
  "undeclared cadence contract")
require_text("docs/muhtari-profile.md" "39375000/656711"
  "Muhtari exact cadence declaration")
require_text("examples/muhtari/main.c" "profile.video_format != LF_VIDEO_INDEX8"
  "public example indexed-format assertion")
require_text("examples/muhtari/main.c" "expected_samples[2] = {54U, 801U}"
  "public example startup and steady sample assertion")
require_text("tests/installed-consumer/muhtari_session.c"
  "profile->video_format == LF_VIDEO_INDEX8"
  "installed Muhtari indexed-format assertion")
require_text("tests/installed-consumer/muhtari_session.c"
  "profile->frame_rate_numerator == 39375000U"
  "installed Muhtari exact-cadence assertion")
require_text("tests/installed-consumer/muhtari_session.c"
  "indexed_image_matches" "installed raw-index image assertion")
require_text("tests/conformance.c" "profile.frame_rate_numerator != 0U"
  "existing profiles undeclared-cadence assertion")
require_text("tests/conformance.c" "LF_VIDEO_RGB24"
  "existing real profile format assertion")

# Snapshot contract and refusal rules are tied to the public declarations,
# profile postconditions, and the generated real-core continuation controls.
require_text("docs/contract.md" "LC-SNAPSHOT-01"
  "snapshot ownership and capability contract")
require_text("docs/contract.md"
  "requires its explicit configuration ID"
  "API 8 configuration-specific capability query")
require_text("docs/contract.md" "LC-SNAPSHOT-05"
  "snapshot persistence boundary contract")
require_text("include/libfuturo/libfuturo.h" "lf_get_snapshot_size"
  "public snapshot declarations")
require_text("include/libfuturo/libfuturo.h" "LF_INVALID_ARGUMENT"
  "public unloaded snapshot status")
require_text("include/libfuturo/libfuturo.h"
  "battery-backed MMC1 content with SHA-256 digest"
  "public battery-backed snapshot route")
require_text("include/libfuturo/libfuturo.h"
  "qualified battery-free fresh-process exception"
  "public qualified fresh-process exception")
require_text("include/libfuturo/libfuturo.h"
  "separate battery-backed fresh-process exception applies only"
  "public exact battery-backed fresh-process boundary")
require_text("include/libfuturo/libfuturo.h"
  "40,976-byte"
  "public generated battery fixture extent")
require_text("include/libfuturo/libfuturo.h"
  "preserve the selected R3 bytes and host acknowledgment"
  "public battery-backed save custody")
require_text("include/libfuturo/libfuturo.h"
  "Stable identity must match the LFSNAP2 envelope"
  "public cross-process stable identity fields")
require_text("include/libfuturo/libfuturo.h"
  "successful-load epoch rejects snapshots from stale successful loads"
  "public same-instance load-epoch limit")
require_text("include/libfuturo/libfuturo.h" "not cross-process identity"
  "public load-epoch identity boundary")
require_text("include/libfuturo/libfuturo.h" "host owns checkpoint I/O"
  "public host-owned checkpoint I/O")
require_text("docs/contract.md"
  "stable identity includes the `LFSNAP2` envelope version"
  "normative stable snapshot identity")
require_text("docs/contract.md" "not cross-process identity"
  "normative load-epoch identity boundary")
require_text("docs/contract.md" "owns the checkpoint path"
  "normative host-owned checkpoint I/O")
require_text("docs/contract.md"
  "The exact battery-backed fresh-process exception is separately qualified only"
  "normative exact battery-backed fresh-process boundary")
require_text("docs/contract.md"
  "remains local to each instance and is not compared across processes"
  "normative process-local epoch boundary")
require_text("docs/contract.md"
  "Only an explicit successful R2 commit"
  "normative verified selected-save acknowledgment")
require_text("docs/contract.md"
  "does not qualify physical hardware or a browser runtime"
  "normative local consumer qualification boundary")
require_text("docs/nesturbator-profile.md"
  "The battery-free route's stable identity is:"
  "Nesturbator battery-free stable identity")
require_row_excludes("docs/nesturbator-seams.md" "| Snapshots |"
  "Nesturbator seams snapshot claim"
  "reports snapshot support as unavailable"
  "Restore remains optional future work.")
require_text("docs/nesturbator-seams.md"
  "(nesturbator-profile.md#machine-snapshot-capture-and-restore)"
  "Nesturbator seams snapshot profile link")
require_text("docs/nesturbator-seams.md"
  "supports loaded battery-free"
  "Nesturbator seams battery-free same-instance snapshot scope")
require_text("docs/nesturbator-seams.md"
  "Battery-backed snapshot operations are limited"
  "Nesturbator seams battery-backed snapshot scope")
require_text("docs/nesturbator-seams.md"
  "v0.1.12/source" "Nesturbator seams exact snapshot release")
require_text("docs/nesturbator-seams.md"
  "2338608ab184f040620a30d17756f5e06a42d4e3"
  "Nesturbator seams exact snapshot source")
require_text("docs/nesturbator-seams.md"
  "API revision 1" "Nesturbator seams snapshot API revision")
require_text("docs/nesturbator-seams.md"
  "ABI version 1" "Nesturbator seams snapshot ABI version")
require_text("docs/nesturbator-seams.md"
  "behavior revision 9" "Nesturbator seams snapshot behavior revision")
require_text("docs/nesturbator-seams.md"
  "native state format 3" "Nesturbator seams snapshot state format")
require_text("docs/nesturbator-seams.md"
  "`nesturbator-ntsc-v1`" "Nesturbator seams snapshot profile")
require_text("docs/nesturbator-seams.md"
  "`nesturbator-default`" "Nesturbator seams snapshot configuration")
require_text("docs/nesturbator-seams.md"
  "`nesturbator-options-none-v1`" "Nesturbator seams snapshot options")
require_text("docs/nesturbator-seams.md"
  "24,592-byte generated battery-free NROM"
  "Nesturbator seams battery-free snapshot fixture")
require_text("docs/nesturbator-seams.md"
  "e74fae7b6d5d8438e7f0c36f3b86f52eab426166b521bb923a8d93bf6d628235"
  "Nesturbator seams battery-free snapshot digest")
require_text("docs/nesturbator-seams.md"
  "40,976-byte generated MMC1 fixture"
  "Nesturbator seams battery-backed snapshot fixture")
require_text("docs/nesturbator-seams.md"
  "2282919ee95a168d9f37e972bce7858758eccc724bb3e40279b01735244673a9"
  "Nesturbator seams battery-backed snapshot digest")
require_text("docs/nesturbator-seams.md"
  "source and independently relocated installed public consumers"
  "Nesturbator seams source and installed consumer qualification")
require_text("docs/nesturbator-seams.md"
  "local macOS arm64" "Nesturbator seams qualification target")
require_text("docs/nesturbator-seams.md"
  "host owns checkpoint file I/O"
  "Nesturbator seams host-owned checkpoint I/O")
require_text("docs/nesturbator-seams.md"
  "abrupt termination, crash, power loss, `fsync`"
  "Nesturbator seams abrupt recovery limits")
require_text("docs/nesturbator-seams.md"
  "uncertain post-rename recovery"
  "Nesturbator seams post-rename recovery limit")
require_text("docs/nesturbator-seams.md"
  "stable ABI or" "Nesturbator seams stable ABI limit")
require_text("docs/nesturbator-seams.md"
  "snapshot format" "Nesturbator seams stable snapshot format limit")
require_text("docs/nesturbator-seams.md"
  "general portability across builds, cores, or platforms"
  "Nesturbator seams general portability limit")
require_text("docs/nesturbator-seams.md"
  "authentication" "Nesturbator seams authentication limit")
require_text("docs/nesturbator-seams.md"
  "browser runtime" "Nesturbator seams browser qualification limit")
require_text("docs/nesturbator-seams.md"
  "physical hardware qualification" "Nesturbator seams hardware qualification limit")
require_text("docs/nesturbator-profile.md"
  "The separate Phase 14 battery-backed fresh-process identity is:"
  "Nesturbator exact battery-backed fresh-process identity")
require_text("docs/nesturbator-profile.md"
  "B's refusal baseline and generation remain local to B"
  "Nesturbator process-local refusal generation")
require_text("docs/nesturbator-profile.md" "successful-load epoch"
  "Nesturbator successful-load epoch boundary")
require_text("docs/nesturbator-profile.md"
  "Machine snapshot capture and restore" "Nesturbator snapshot profile rules")
require_text("docs/nesturbator-profile.md" "128 MiB"
  "Nesturbator snapshot extent limit")
require_text("docs/contract.md" "profile-defined core media-change token"
  "profile-defined shared media generation rule")
require_text("docs/contract.md" "failed pre-rename staging write"
  "prior selected-save recovery obligation")
require_text("docs/nesturbator-profile.md" "increases by exactly one"
  "changed-byte restore generation rule")
require_text("docs/nesturbator-profile.md" "does not increase"
  "identical-byte restore generation rule")
require_text("docs/nesturbator-profile.md"
  "`LF_UNSUPPORTED` for other battery-backed content"
  "exact profile qualification boundary")
require_text("docs/nesturbator-save-fixture.md"
  "same-successful-load-session" "fixture snapshot session boundary")
require_text("docs/nesturbator-save-fixture.md"
  "### Fresh-process battery-backed A/B qualification"
  "fixture A/B route description")
require_text("docs/nesturbator-save-fixture.md"
  "2,144,280 cumulative NES half-master ticks"
  "independent literal progress oracle")
require_text("docs/nesturbator-save-fixture.md"
  "799 mono signed-16 audio samples all equal to zero"
  "independent literal audio oracle")
require_text("docs/nesturbator-save-fixture.md"
  "[0x03, 0x00, ...]" "complete battery media oracle")
require_text("tests/nesturbator_save_oracle.h"
  "LF_BATTERY_SNAPSHOT_REPLAY_TICKS UINT64_C(2144280)"
  "source battery replay oracle literal")
require_text("tests/nesturbator_save_oracle.h"
  "LF_BATTERY_SNAPSHOT_REPLAY_AUDIO_SAMPLES 799U"
  "source battery audio oracle literal")
require_text("tests/nesturbator_session.c"
  "exercise_battery_snapshot_recovery"
  "source battery snapshot recovery assertion")
require_text("tests/installed-consumer/nesturbator_session.c"
  "exercise_installed_battery_snapshot_recovery"
  "installed battery snapshot recovery assertion")
require_text("tests/nesturbator_session.c"
  "--snapshot-battery-process-capture"
  "source battery fresh-process handler")
require_text("tests/installed-consumer/nesturbator_session.c"
  "--snapshot-battery-process-capture"
  "installed battery fresh-process handler")
require_text("CMakeLists.txt"
  "nesturbator_battery_fresh_process_snapshot"
  "required source battery fresh-process CTest")
require_text("CMakeLists.txt"
  "-DSOURCE_MODE=battery"
  "source battery route mode")
require_text("scripts/check.sh"
  "source_battery_fresh_process_snapshot|required"
  "required source battery evidence row")
require_text("scripts/check.sh"
  "installed_consumer_battery_fresh_process_snapshot|required"
  "required relocated installed battery evidence row")
require_text("scripts/check.sh"
  "--battery-fresh-process-snapshot"
  "canonical relocated installed battery route")
foreach(_consumer IN ITEMS
    tests/nesturbator_session.c
    tests/installed-consumer/nesturbator_session.c)
  require_text("${_consumer}"
    "refusal-vector=continuation,media,generation,selected-save,ack"
    "source/installed refusal and host acknowledgment assertion")
  require_text("${_consumer}" "battery_snapshot_advance_literal"
    "source/installed independent literal replay assertion")
endforeach()
require_text("tests/nesturbator_session.c"
  "snapshot envelope rejection preserves literal continuation"
  "snapshot refusal continuation assertion")
require_text("tests/nesturbator_session.c" "native_payload_corrupt"
  "native snapshot payload refusal case")
require_text("tests/nesturbator_session.c" "content_digest"
  "native snapshot content identity refusal case")
require_text("src/nesturbator_adapter.c"
  "LF_SNAPSHOT_CONTENT_DIGEST_OFFSET"
  "native snapshot content identity preflight field")
require_text("tests/nesturbator_session.c"
  "snapshot short capacity after reload preserves canaries and progress"
  "snapshot reload capacity assertion")
require_text("tests/nesturbator_session.c"
  "snapshot wrong continuation oracle" "snapshot negative oracle control")
require_text("tests/nesturbator_snapshot_capability_controls.c"
  "run_snapshot_process_capture(checkpoint_path)"
  "actual A handler capability control")
require_text("tests/nesturbator_snapshot_capability_controls.c"
  "run_snapshot_process_restore(checkpoint_path, 0)"
  "actual B handler capability control")
require_text("tests/nesturbator_snapshot_capability_controls.c"
  "denied A did not fail before all snapshot operations"
  "denied A zero-snapshot-call assertion")
require_text("tests/nesturbator_snapshot_capability_controls.c"
  "denied B did not fail before all snapshot operations"
  "denied B zero-snapshot-call assertion")
require_text("CMakeLists.txt"
  "add_required_consumer_test(nesturbator_source_snapshot_capability_controls"
  "required source capability-control registration")
require_text("CMakeLists.txt"
  "add_required_consumer_test(nesturbator_installed_snapshot_capability_controls"
  "required installed capability-control registration")
require_text("scripts/check.sh"
  "nesturbator_source_snapshot_capability_controls"
  "canonical required source capability control")
require_text("scripts/check.sh"
  "nesturbator_installed_snapshot_capability_controls"
  "canonical required installed capability control")
require_text("scripts/check.sh"
  "snapshot_capability_controls: route=source entries=A,B denied=zero-snapshot-calls result=pass"
  "canonical source capability-control marker")
require_text("scripts/check.sh"
  "snapshot_capability_controls: route=installed entries=A,B denied=zero-snapshot-calls result=pass"
  "canonical installed capability-control marker")

# API 8's exact profile exception is connected to the real public adapter,
# source and moved-installed consumers, and current route validator. These
# checks extend the traceability surface without weakening API 7 assertions.
foreach(_claim IN ITEMS
    "API 8 Muhtari exception"
    "d58f125297c4d63a7a8108112a5eafff6f53a76a"
    "muhtari-ntsc-v2"
    "136cbead3da4bde24ea23acf36eb8daacced88074bbe021888aa4e17d987195e"
    "captures R2 after"
    "SaveKey page write pending"
    "Receiver generation is compared only"
    "pre-rename staging-write failure")
  require_text("docs/contract.md" "${_claim}" "API 8 public contract")
endforeach()
require_text("include/libfuturo/libfuturo.h"
  "separate API 8 battery-backed exception" "API 8 public declaration boundary")
require_text("include/libfuturo/libfuturo.h"
  "136cbead3da4bde24ea23acf36eb8daacced88074bbe021888aa4e17d987195e"
  "API 8 exact fixture identity")
require_text("include/libfuturo/libfuturo.h"
  "frame 2 while the SaveKey write to aggregate offset 2051 is pending"
  "API 8 pending-boundary declaration")
require_text("include/libfuturo/libfuturo.h"
  "muhtari-ntsc-battery-diagnostic configuration; the NULL selector returns"
  "API 8 explicit capability selector")
require_text("docs/muhtari-profile.md"
  "LIBFUTURO_MUHTARI_API_REVISION=8" "API 8 explicit selector")
require_text("docs/muhtari-profile.md"
  "libfuturo_MUHTARI_SOURCE_REVISION" "exported API 8 package identity")
require_text("docs/muhtari-profile.md"
  "API 7 remains the existing/default API selection"
  "API 7 default selection preservation")
require_text("docs/muhtari-profile.md"
  "base package still has Muhtari disabled by default"
  "default-off base package preservation")
require_text("docs/muhtari-snapshot-fixture.md"
  "The source and moved-installed public routes each run a fresh-process A/B"
  "API 8 source and moved-installed proof")
require_text("docs/muhtari-snapshot-fixture.md"
  "checksum-valid native semantic-invalid state"
  "API 8 native semantic refusal")
require_text("docs/muhtari-snapshot-fixture.md"
  "they do not establish crash, abrupt-exit"
  "API 8 crash-recovery boundary")

foreach(_symbol IN ITEMS
    muhtari_get_versions
    muhtari_create
    muhtari_destroy
    muhtari_get_info
    muhtari_run_frame
    muhtari_state_size
    muhtari_save_state
    muhtari_load_state
    muhtari_get_battery
    muhtari_load
    muhtari_set_input_ex)
  require_text("src/muhtari_adapter.c" "${_symbol}"
    "integrated API 8 adapter entry ${_symbol}")
endforeach()
file(READ "${_project_root}/src/muhtari_adapter.c" _muhtari_adapter)
foreach(_symbol IN ITEMS
    "muhtari_probe("
    "muhtari_get_hsc_rom("
    "muhtari_power_cycle("
    "core_status = muhtari_set_input("
    "muhtari_get_memory("
    "muhtari_get_counters(")
  string(FIND "${_muhtari_adapter}" "${_symbol}" _excluded_symbol_index)
  if(NOT _excluded_symbol_index EQUAL -1)
    message(FATAL_ERROR
      "API 8 adapter must keep the documented opt-out ${_symbol} unwrapped")
  endif()
endforeach()
require_text("tests/installed-consumer/muhtari_snapshot.c"
  "muhtari_api8_snapshot_contract" "API 8 public snapshot assertion")
require_text("tests/installed-consumer/muhtari_snapshot_faults.h"
  "LF_MUHTARI_FAULT_NATIVE_SEMANTIC_INVALID"
  "API 8 checksum-valid semantic-invalid mutation")
require_text("tests/installed-consumer/muhtari_snapshot.c"
  "event=pre-rename-failure-preserved-r3"
  "API 8 host-save custody and failure assertion")
require_text("tests/installed-consumer/muhtari_snapshot_oracle.h"
  "LF_MUHTARI_SNAPSHOT_R2_SAVEKEY_VALUE UINT8_C(0xFF)"
  "API 8 R2 pending SaveKey literal")
require_text("tests/installed-consumer/muhtari_snapshot_oracle.h"
  "LF_MUHTARI_SNAPSHOT_R3_SAVEKEY_VALUE UINT8_C(0x5A)"
  "API 8 R3 publication literal")
require_text("CMakeLists.txt" "NAME muhtari_api8_source_fresh_process"
  "API 8 source fresh-process registration")
require_text("tests/installed-consumer/CMakeLists.txt"
  "muhtari_api8_installed_fresh_process"
  "API 8 moved-installed fresh-process registration")
require_text("CMakeLists.txt" "NAME muhtari_api8_relocated_consumer"
  "API 8 moved-prefix consumer route")
require_text("cmake/ValidateMuhtariApi8Results.cmake"
  "snapshot_boundary|R2-frame2-pending-savekey-write"
  "API 8 exact pending-boundary result validation")
require_text("cmake/ValidateMuhtariApi8Results.cmake"
  "api8_validate_pair" "API 8 independent route report validation")
require_text("scripts/check-muhtari-api8.sh"
  "RESULT_CASES=muhtari-api8-actual" "API 8 production result validation")

# GabbaBoy's exact DMG MBC1 snapshot/save exception must remain discoverable
# from both the public profile and shared contract. Keep the exact support
# boundary scoped to its evidence table row so explanatory exclusions remain
# permitted elsewhere in the documents.
require_file("docs/support/gabbaboy-dmg-mbc1-snapshot.md"
  "GabbaBoy DMG MBC1 snapshot support record")
require_text("docs/gabbaboy-profile.md"
  "[DMG MBC1 snapshot support record](support/gabbaboy-dmg-mbc1-snapshot.md)"
  "GabbaBoy profile support link")
require_text("docs/contract.md"
  "[DMG MBC1 snapshot support record](support/gabbaboy-dmg-mbc1-snapshot.md)"
  "shared contract support link")
foreach(_claim IN ITEMS
    "gabbaboy-dmg-v1` / `gabbaboy-dmg-default"
    "DMG MBC1 type `$03`"
    "32,768-byte ROM, 8,192-byte battery RAM"
    "SHA-256 `6a390ee39a3a8d72d84d924241332e6308aebe32a3b34d489ec44e8ddeb85c1a`"
    "API / DMG behavior revision | 1 / 4"
    "Native state format / behavior | 1 / 1"
    "Snapshot adapter API / behavior | 1 / 5"
    "Darwin / arm64"
    "LF_BUILD_ID"
    "lf_get_snapshot_size"
    "1 MiB"
    "host-selected save R3"
    "pre-rename replacement failure"
    "Only orderly close and process"
    "not establish concurrent-call guarantees"
    "stable cross-build format"
    "mGBA save/state"
    "Playstead cutover"
    "trusted in-process")
  require_text("docs/support/gabbaboy-dmg-mbc1-snapshot.md" "${_claim}"
    "GabbaBoy MBC1 support claim ${_claim}")
endforeach()
require_row_excludes("docs/gabbaboy-profile.md" "| Snapshots |"
  "GabbaBoy profile snapshot scope row"
  "all Game Boy cartridges" "portable cross-build format"
  "Playstead cutover")
require_absent_text("docs/gabbaboy-profile.md"
  "This source-only result does not qualify a fresh-process snapshot/save journey"
  "stale GabbaBoy source-only snapshot qualification wording")
require_text("tests/installed-consumer/relocate-gabbaboy.sh"
  "dmg_api_revision=1\\ndmg_behavior_revision=4"
  "installed report DMG API/behavior revision tuple")
require_text("scripts/check.sh"
  "dmg_api_revision=1\\ndmg_behavior_revision=4"
  "source report DMG API/behavior revision tuple")
require_text("cmake/ValidateGabbaBoyResults.cmake"
  "dmg_api_revision|1" "installed validator DMG API revision")
require_text("cmake/ValidateGabbaBoyResults.cmake"
  "dmg_behavior_revision|4" "installed validator DMG behavior revision")
require_text("tests/gabbaboy_result_controls.cmake"
  "dmg-behavior-revision-3" "stale DMG behavior revision mutation")
require_text("tests/gabbaboy_result_controls.cmake"
  "wrong_dmg_api_revision" "DMG API revision mutation")

message(STATUS
  "contract traceability: shared obligations, snapshot identity/epoch/capability controls, battery limits, and literal consumer evidence are linked")

include("${CMAKE_CURRENT_LIST_DIR}/ValidateMuhtariDocs.cmake")
