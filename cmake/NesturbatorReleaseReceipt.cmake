# Dependency-free validation for the immutable Nesturbator v0.1.35 release
# receipt. The archive SHA-256 is the trust anchor; this parser checks that the
# receipt's semantic bindings agree with that exact archive and source.

set(_lf_nesturbator_receipt_sha256
  "901c2bfe742436f3657ae2404e509937933b0677449d2ba1f6ec09b6eb730e3b")
set(_lf_nesturbator_archive_name
  "nesturbator-0.1.35-library-macos-arm64.zip")
set(_lf_nesturbator_archive_sha256
  "281728b16b7cc541bf022307d580cb4629491502c3017e0d8c785ba4bb9fb0e2")
set(_lf_nesturbator_source_commit "4053e59bc654997383844dc7b9de39436123d7bb")

function(_lf_nesturbator_receipt_read json out_value expected_type)
  set(_path ${ARGN})
  string(JSON _type ERROR_VARIABLE _type_error TYPE "${json}" ${_path})
  string(JSON _value ERROR_VARIABLE _value_error GET "${json}" ${_path})
  if(_type_error OR _value_error OR
     NOT "${_type}" STREQUAL "${expected_type}")
    string(JOIN "." _path_text ${_path})
    message(FATAL_ERROR
      "Nesturbator release receipt: missing or mistyped ${_path_text}")
  endif()
  set("${out_value}" "${_value}" PARENT_SCOPE)
endfunction()

function(_lf_nesturbator_receipt_expect json expected_type expected_value)
  set(_path ${ARGN})
  _lf_nesturbator_receipt_read("${json}" _actual "${expected_type}" ${_path})
  if(NOT "${_actual}" STREQUAL "${expected_value}")
    string(JOIN "." _path_text ${_path})
    message(FATAL_ERROR
      "Nesturbator release receipt: ${_path_text} differs from the pinned release")
  endif()
endfunction()

function(_lf_nesturbator_receipt_array_contains json expected_value)
  set(_path ${ARGN})
  string(JSON _count ERROR_VARIABLE _length_error LENGTH "${json}" ${_path})
  if(_length_error OR _count LESS 1)
    string(JOIN "." _path_text ${_path})
    message(FATAL_ERROR
      "Nesturbator release receipt: ${_path_text} is missing or empty")
  endif()
  math(EXPR _last "${_count} - 1")
  set(_found FALSE)
  foreach(_index RANGE 0 ${_last})
    string(JSON _item ERROR_VARIABLE _item_error GET "${json}" ${_path} ${_index})
    if(NOT _item_error AND "${_item}" STREQUAL "${expected_value}")
      set(_found TRUE)
    endif()
  endforeach()
  if(NOT _found)
    string(JOIN "." _path_text ${_path})
    message(FATAL_ERROR
      "Nesturbator release receipt: ${_path_text} omits a required value")
  endif()
endfunction()

function(lf_nesturbator_validate_release_receipt_json receipt_json)
  _lf_nesturbator_receipt_expect("${receipt_json}" NUMBER 3 schema_version)
  _lf_nesturbator_receipt_expect("${receipt_json}" STRING
    provider-release-asset receipt_kind)
  _lf_nesturbator_receipt_expect("${receipt_json}" STRING 0.1.35 release version)
  _lf_nesturbator_receipt_expect("${receipt_json}" STRING v0.1.35 release tag)
  _lf_nesturbator_receipt_expect("${receipt_json}" STRING
    "${_lf_nesturbator_source_commit}" release source_commit)
  _lf_nesturbator_receipt_expect("${receipt_json}" STRING
    provider-ntsc-release.json release receipt_asset_name)
  _lf_nesturbator_receipt_expect("${receipt_json}" NUMBER 144 release candidate_pr_number)
  _lf_nesturbator_receipt_expect("${receipt_json}" NUMBER 145 release release_pr_number)

  # Bind the candidate PR, tested merge, main commit, release PR, and published
  # release commit to one another. The receipt records the source workflow
  # before publication, so its in-progress status is expected here; the public
  # run's final status is checked by the standalone verifier.
  _lf_nesturbator_receipt_expect("${receipt_json}" STRING
    768794e0f4ef70e3b79197b0a024904a4eee525a release candidate_pr_head_sha)
  _lf_nesturbator_receipt_expect("${receipt_json}" STRING
    e161d30c2244f39fceca297a967b3d6ed027ab9c release candidate_pr_tested_merge_sha)
  _lf_nesturbator_receipt_expect("${receipt_json}" STRING
    48a4681006e083fba3fbd7fd802f9fafeb7688f0 release candidate_pr_merge_commit_sha)
  _lf_nesturbator_receipt_expect("${receipt_json}" STRING
    48a4681006e083fba3fbd7fd802f9fafeb7688f0 release implementation_main_commit)
  _lf_nesturbator_receipt_expect("${receipt_json}" STRING
    release-please--branches--main release release_pr_head_ref)
  _lf_nesturbator_receipt_expect("${receipt_json}" STRING
    aa166b423aab20ce43097add0f0e4b69c0c4a45a release release_pr_head_sha)
  _lf_nesturbator_receipt_expect("${receipt_json}" STRING
    063fc3a06fbb1154986a6f89b00181aac0d92795 release release_pr_tested_merge_sha)
  _lf_nesturbator_receipt_expect("${receipt_json}" STRING
    "${_lf_nesturbator_source_commit}" release release_pr_merge_commit_sha)

  foreach(_ci_binding exact_candidate)
    _lf_nesturbator_receipt_expect("${receipt_json}" NUMBER 144
      linked_ci ${_ci_binding} pr_number)
    _lf_nesturbator_receipt_expect("${receipt_json}" STRING pull_request
      linked_ci ${_ci_binding} event)
    _lf_nesturbator_receipt_expect("${receipt_json}" STRING completed
      linked_ci ${_ci_binding} status)
    _lf_nesturbator_receipt_expect("${receipt_json}" STRING success
      linked_ci ${_ci_binding} conclusion)
    _lf_nesturbator_receipt_expect("${receipt_json}" STRING
      .github/workflows/ci.yml linked_ci ${_ci_binding} workflow_path)
  endforeach()
  _lf_nesturbator_receipt_expect("${receipt_json}" STRING
    768794e0f4ef70e3b79197b0a024904a4eee525a linked_ci exact_candidate head_sha)
  _lf_nesturbator_receipt_expect("${receipt_json}" STRING
    e161d30c2244f39fceca297a967b3d6ed027ab9c
    linked_ci exact_candidate tested_checkout_sha)
  _lf_nesturbator_receipt_expect("${receipt_json}" STRING push
    linked_ci main event)
  _lf_nesturbator_receipt_expect("${receipt_json}" STRING completed
    linked_ci main status)
  _lf_nesturbator_receipt_expect("${receipt_json}" STRING success
    linked_ci main conclusion)
  _lf_nesturbator_receipt_expect("${receipt_json}" STRING
    48a4681006e083fba3fbd7fd802f9fafeb7688f0 linked_ci main head_sha)
  _lf_nesturbator_receipt_expect("${receipt_json}" STRING
    48a4681006e083fba3fbd7fd802f9fafeb7688f0
    linked_ci main tested_checkout_sha)
  _lf_nesturbator_receipt_expect("${receipt_json}" NUMBER 145
    linked_ci release_pr pr_number)
  _lf_nesturbator_receipt_expect("${receipt_json}" STRING pull_request
    linked_ci release_pr event)
  _lf_nesturbator_receipt_expect("${receipt_json}" STRING completed
    linked_ci release_pr status)
  _lf_nesturbator_receipt_expect("${receipt_json}" STRING success
    linked_ci release_pr conclusion)
  _lf_nesturbator_receipt_expect("${receipt_json}" STRING
    aa166b423aab20ce43097add0f0e4b69c0c4a45a linked_ci release_pr head_sha)
  _lf_nesturbator_receipt_expect("${receipt_json}" STRING
    063fc3a06fbb1154986a6f89b00181aac0d92795
    linked_ci release_pr tested_checkout_sha)
  _lf_nesturbator_receipt_expect("${receipt_json}" STRING push
    linked_ci release_source event)
  _lf_nesturbator_receipt_expect("${receipt_json}" NUMBER 50048965661
    linked_ci release_source run_id)
  _lf_nesturbator_receipt_expect("${receipt_json}" STRING
    "${_lf_nesturbator_source_commit}" linked_ci release_source head_sha)
  _lf_nesturbator_receipt_expect("${receipt_json}" STRING in_progress
    linked_ci release_source status)
  _lf_nesturbator_receipt_expect("${receipt_json}" STRING Release
    linked_ci release_source workflow_name)
  _lf_nesturbator_receipt_expect("${receipt_json}" STRING
    .github/workflows/release.yml linked_ci release_source workflow_path)

  _lf_nesturbator_receipt_expect("${receipt_json}" NUMBER 1 compatibility abi)
  _lf_nesturbator_receipt_expect("${receipt_json}" NUMBER 26
    compatibility behaviour_revision)
  _lf_nesturbator_receipt_expect("${receipt_json}" NUMBER 13
    compatibility state_format)
  _lf_nesturbator_receipt_expect("${receipt_json}" STRING release-asset
    distribution receipt_delivery)
  _lf_nesturbator_receipt_expect("${receipt_json}" BOOLEAN OFF
    distribution rom_in_component_archives)
  _lf_nesturbator_receipt_expect("${receipt_json}" STRING
    "after required CI and before release publication" verification capture_point)

  string(JSON _asset_count ERROR_VARIABLE _asset_length_error LENGTH
    "${receipt_json}" release assets)
  if(_asset_length_error OR _asset_count LESS 1)
    message(FATAL_ERROR "Nesturbator release receipt: release.assets is missing")
  endif()
  math(EXPR _asset_last "${_asset_count} - 1")
  set(_matching_assets 0)
  foreach(_index RANGE 0 ${_asset_last})
    _lf_nesturbator_receipt_read("${receipt_json}" _name STRING
      release assets ${_index} name)
    if(_name STREQUAL _lf_nesturbator_archive_name)
      math(EXPR _matching_assets "${_matching_assets} + 1")
      _lf_nesturbator_receipt_expect("${receipt_json}" NUMBER 147087
        release assets ${_index} size)
      _lf_nesturbator_receipt_expect("${receipt_json}" STRING
        "${_lf_nesturbator_archive_sha256}" release assets ${_index} sha256)
    endif()
  endforeach()
  if(NOT _matching_assets EQUAL 1)
    message(FATAL_ERROR
      "Nesturbator release receipt: expected exactly one matching macOS arm64 library asset")
  endif()

  string(JSON _checksum_count ERROR_VARIABLE _checksum_length_error LENGTH
    "${receipt_json}" checksums entries)
  if(_checksum_length_error OR _checksum_count LESS 1)
    message(FATAL_ERROR "Nesturbator release receipt: checksums.entries is missing")
  endif()
  math(EXPR _checksum_last "${_checksum_count} - 1")
  set(_matching_checksums 0)
  foreach(_index RANGE 0 ${_checksum_last})
    _lf_nesturbator_receipt_read("${receipt_json}" _name STRING
      checksums entries ${_index} name)
    if(_name STREQUAL _lf_nesturbator_archive_name)
      math(EXPR _matching_checksums "${_matching_checksums} + 1")
      _lf_nesturbator_receipt_expect("${receipt_json}" STRING
        "${_lf_nesturbator_archive_sha256}" checksums entries ${_index} sha256)
    endif()
  endforeach()
  if(NOT _matching_checksums EQUAL 1)
    message(FATAL_ERROR
      "Nesturbator release receipt: expected exactly one matching SHA256SUMS entry")
  endif()

  _lf_nesturbator_receipt_expect("${receipt_json}" STRING DABG scenario game)
  _lf_nesturbator_receipt_expect("${receipt_json}" STRING Zlib
    scenario rights spdx_id)
  _lf_nesturbator_receipt_expect("${receipt_json}" STRING
    5ecc60b6af3f726851bfeb1c2555388c5953e0c0
    scenario rights license_source_commit)
  _lf_nesturbator_receipt_expect("${receipt_json}" STRING
    https://raw.githubusercontent.com/NovaSquirrel/DABG/5ecc60b6af3f726851bfeb1c2555388c5953e0c0/LICENSE.txt
    scenario rights license_url)
  _lf_nesturbator_receipt_expect("${receipt_json}" STRING
    docs/licenses/DABG-ZLIB-LICENSE.txt
    scenario rights required_notice distribution_path)
  _lf_nesturbator_receipt_expect("${receipt_json}" STRING
    tests/roms/licenses/DABG-ZLIB-LICENSE.txt
    scenario rights required_notice path)
  foreach(_permitted_use any-purpose commercial-use alteration redistribution)
    _lf_nesturbator_receipt_array_contains("${receipt_json}" "${_permitted_use}"
      scenario rights permitted_uses)
  endforeach()
  foreach(_restriction preserve-origin-and-authorship mark-altered-source
      retain-unmodified-source-notice downstream-rom-carries-notice)
    _lf_nesturbator_receipt_array_contains("${receipt_json}" "${_restriction}"
      scenario rights restrictions)
  endforeach()
  _lf_nesturbator_receipt_read("${receipt_json}" _rom_sha STRING inputs rom_sha256)
  string(LENGTH "${_rom_sha}" _rom_sha_length)
  if(NOT _rom_sha_length EQUAL 64 OR NOT _rom_sha MATCHES "^[0-9a-f]+$")
    message(FATAL_ERROR
      "Nesturbator release receipt: ROM identity is not a SHA-256 digest")
  endif()
endfunction()

function(lf_nesturbator_prepare_release_receipt source_file private_file out_sha256)
  if(EXISTS "${private_file}" OR IS_SYMLINK "${private_file}")
    message(FATAL_ERROR
      "Nesturbator experimental package: the private checked-receipt path already exists")
  endif()
  # Check the opened file descriptor so replacing a path with a FIFO or
  # symlink cannot block or redirect the copy. Bound reads even if it grows.
  find_program(_nesturbator_python NAMES python3 REQUIRED)
  set(_receipt_bytes 76529)
  execute_process(COMMAND "${_nesturbator_python}" -I -c [=[
import os, stat, sys
source, destination, size_text = sys.argv[1:]
size = int(size_text)
invalid = "receipt is missing, not a regular file, or symlinked"
try:
    fd = os.open(source, os.O_RDONLY | os.O_NONBLOCK | os.O_NOFOLLOW)
except OSError:
    sys.exit(invalid)
info = os.fstat(fd)
if not stat.S_ISREG(info.st_mode):
    os.close(fd)
    sys.exit(invalid)
with os.fdopen(fd, "rb", buffering=0) as stream:
    if info.st_size != size:
        sys.exit("receipt byte length differs from the selected release receipt")
    data = stream.read(size + 1)
    if len(data) != size:
        sys.exit("receipt byte length changed during acquisition")
with open(destination, "xb") as output:
    output.write(data)
]=] "${source_file}" "${private_file}" "${_receipt_bytes}"
    RESULT_VARIABLE _copy_result ERROR_VARIABLE _copy_error
    ERROR_STRIP_TRAILING_WHITESPACE)
  if(NOT _copy_result STREQUAL "0")
    message(FATAL_ERROR "Nesturbator experimental package: ${_copy_error}")
  endif()
  file(SIZE "${private_file}" _private_size)
  if(NOT _private_size EQUAL _receipt_bytes)
    message(FATAL_ERROR "Nesturbator experimental package: private receipt size differs")
  endif()
  file(SHA256 "${private_file}" _receipt_sha256)
  if(NOT _receipt_sha256 STREQUAL _lf_nesturbator_receipt_sha256)
    message(FATAL_ERROR
      "Nesturbator experimental package: receipt SHA-256 differs from the selected release receipt")
  endif()
  file(READ "${private_file}" _receipt_json)
  lf_nesturbator_validate_release_receipt_json("${_receipt_json}")
  set("${out_sha256}" "${_receipt_sha256}" PARENT_SCOPE)
endfunction()

function(lf_nesturbator_validate_release_receipt_members receipt_file package_root)
  file(READ "${receipt_file}" _receipt_json)
  set(_receipt_inputs
    "docs/provider-ntsc.json|profile_sha256"
    "docs/provider-ntsc.md|provider_guide_sha256"
    "docs/nrom-gameplay.md|gameplay_guide_sha256"
    "THIRD-PARTY-NOTICES.md|third_party_notices_sha256"
    "docs/licenses/DABG-ZLIB-LICENSE.txt|dabg_license_sha256")
  file(REAL_PATH "${package_root}" _package_root_real)
  foreach(_entry IN LISTS _receipt_inputs)
    string(REPLACE "|" ";" _parts "${_entry}")
    list(GET _parts 0 _relative_path)
    list(GET _parts 1 _input_key)
    _lf_nesturbator_receipt_read("${_receipt_json}" _expected_sha STRING
      inputs ${_input_key})
    set(_member "${_package_root_real}/${_relative_path}")
    if(NOT EXISTS "${_member}" OR IS_DIRECTORY "${_member}" OR
       IS_SYMLINK "${_member}")
      message(FATAL_ERROR
        "Nesturbator experimental package: receipt-bound member is missing or symlinked: ${_relative_path}")
    endif()
    file(REAL_PATH "${_member}" _member_real)
    string(FIND "${_member_real}" "${_package_root_real}/" _member_prefix)
    if(NOT _member_prefix EQUAL 0)
      message(FATAL_ERROR
        "Nesturbator experimental package: receipt-bound member escapes the package: ${_relative_path}")
    endif()
    file(SHA256 "${_member_real}" _actual_sha)
    if(NOT _actual_sha STREQUAL _expected_sha)
      message(FATAL_ERROR
        "Nesturbator experimental package: receipt input digest differs: ${_relative_path}")
    endif()
    if(_input_key STREQUAL "profile_sha256")
      set(LIBFUTURO_NESTURBATOR_PROVIDER_PROFILE_SHA256
        "${_expected_sha}" PARENT_SCOPE)
    elseif(_input_key STREQUAL "provider_guide_sha256")
      set(LIBFUTURO_NESTURBATOR_PROVIDER_GUIDE_SHA256
        "${_expected_sha}" PARENT_SCOPE)
    elseif(_input_key STREQUAL "gameplay_guide_sha256")
      set(LIBFUTURO_NESTURBATOR_GAMEPLAY_GUIDE_SHA256
        "${_expected_sha}" PARENT_SCOPE)
    elseif(_input_key STREQUAL "third_party_notices_sha256")
      set(LIBFUTURO_NESTURBATOR_THIRD_PARTY_NOTICES_SHA256
        "${_expected_sha}" PARENT_SCOPE)
    elseif(_input_key STREQUAL "dabg_license_sha256")
      set(LIBFUTURO_NESTURBATOR_DABG_LICENSE_SHA256
        "${_expected_sha}" PARENT_SCOPE)
    endif()
  endforeach()

  _lf_nesturbator_receipt_read("${_receipt_json}" _receipt_license_sha STRING
    scenario rights license_text_sha256)
  _lf_nesturbator_receipt_read("${_receipt_json}" _notice_license_sha STRING
    scenario rights required_notice sha256)
  _lf_nesturbator_receipt_read("${_receipt_json}" _input_license_sha STRING
    inputs dabg_license_sha256)
  if(NOT _receipt_license_sha STREQUAL _notice_license_sha OR
     NOT _receipt_license_sha STREQUAL _input_license_sha)
    message(FATAL_ERROR
      "Nesturbator experimental package: DABG Zlib license and required notice identities differ")
  endif()
  set(_dabg_license "${_package_root_real}/docs/licenses/DABG-ZLIB-LICENSE.txt")
  file(READ "${_dabg_license}" _dabg_license_text LIMIT 1024)
  if(NOT _dabg_license_text MATCHES "^The zlib License")
    message(FATAL_ERROR
      "Nesturbator experimental package: DABG notice is not the pinned Zlib license")
  endif()
  file(READ "${_package_root_real}/THIRD-PARTY-NOTICES.md" _notices)
  if(NOT _notices MATCHES "DABG" OR NOT _notices MATCHES "Zlib")
    message(FATAL_ERROR
      "Nesturbator experimental package: third-party notices omit the DABG Zlib attribution")
  endif()

  set(_package_license "${_package_root_real}/LICENSE")
  if(NOT EXISTS "${_package_license}" OR IS_DIRECTORY "${_package_license}" OR
     IS_SYMLINK "${_package_license}")
    message(FATAL_ERROR
      "Nesturbator experimental package: its pinned LICENSE is missing or symlinked")
  endif()
  file(READ "${_package_license}" _package_license_text LIMIT 128)
  if(NOT _package_license_text MATCHES "^MIT License")
    message(FATAL_ERROR
      "Nesturbator experimental package: LICENSE does not identify the packaged MIT license")
  endif()
  file(SHA256 "${_package_license}" LIBFUTURO_NESTURBATOR_LICENSE_SHA256)
  set(LIBFUTURO_NESTURBATOR_LICENSE_SHA256
    "${LIBFUTURO_NESTURBATOR_LICENSE_SHA256}" PARENT_SCOPE)
endfunction()
