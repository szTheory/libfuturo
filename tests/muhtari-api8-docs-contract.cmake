cmake_minimum_required(VERSION 3.25)

if(NOT DEFINED PROJECT_ROOT OR PROJECT_ROOT STREQUAL "")
  get_filename_component(PROJECT_ROOT "${CMAKE_CURRENT_LIST_DIR}/.." ABSOLUTE)
endif()
get_filename_component(_project_root "${PROJECT_ROOT}" REALPATH)
set(_validator "${_project_root}/cmake/ValidateMuhtariDocs.cmake")
if(NOT EXISTS "${_validator}")
  message(FATAL_ERROR
    "muhtari_api8_docs_contract: production documentation validator is missing")
endif()

string(RANDOM LENGTH 12 ALPHABET 0123456789abcdef _scratch_id)
if(DEFINED ENV{TMPDIR} AND NOT "$ENV{TMPDIR}" STREQUAL "")
  set(_temporary_directory "$ENV{TMPDIR}")
else()
  set(_temporary_directory "/tmp")
endif()
set(_scratch "${_temporary_directory}/muhtari-api8-docs-contract-${_scratch_id}")
file(MAKE_DIRECTORY "${_scratch}")

function(copy_document_baseline target_root)
  file(MAKE_DIRECTORY "${target_root}")
  file(COPY "${_project_root}/docs" DESTINATION "${target_root}")
  file(COPY_FILE "${_project_root}/README.md" "${target_root}/README.md")
endfunction()

copy_document_baseline("${_scratch}/baseline")
execute_process(
  COMMAND "${CMAKE_COMMAND}" "-DROOT=${_scratch}/baseline" -P "${_validator}"
  RESULT_VARIABLE _baseline_result
  OUTPUT_VARIABLE _baseline_stdout
  ERROR_VARIABLE _baseline_stderr
)
if(NOT _baseline_result EQUAL 0 OR
   NOT "${_baseline_stdout}${_baseline_stderr}" MATCHES
      "muhtari_api8_documentation_contract: exact profile, fixture, pending-page route, host custody, and limits verified" OR
   NOT "${_baseline_stdout}${_baseline_stderr}" MATCHES
      "muhtari_api8_pal_documentation_contract: exact released profile, output, scoped targets, and explicit limits verified")
  file(REMOVE_RECURSE "${_scratch}")
  message(FATAL_ERROR
    "muhtari_api8_docs_contract: valid baseline rejected: ${_baseline_stdout}${_baseline_stderr}")
endif()

function(assert_duplicate_heading_rejected name heading contradictory_claim expected_reason)
  set(_mutation_root "${_scratch}/${name}")
  copy_document_baseline("${_mutation_root}")
  file(APPEND "${_mutation_root}/docs/muhtari-profile.md"
    "\n${heading}\n${contradictory_claim}\n")
  execute_process(
    COMMAND "${CMAKE_COMMAND}" "-DROOT=${_mutation_root}" -P "${_validator}"
    RESULT_VARIABLE _result
    OUTPUT_VARIABLE _stdout
    ERROR_VARIABLE _stderr
  )
  set(_output "${_stdout}${_stderr}")
  if(_result EQUAL 0)
    file(REMOVE_RECURSE "${_scratch}")
    message(FATAL_ERROR
      "muhtari_api8_docs_contract: ${name} contradictory duplicate heading was accepted")
  endif()
  string(FIND "${_output}" "duplicate ${expected_reason}" _reason_index)
  if(_reason_index EQUAL -1)
    file(REMOVE_RECURSE "${_scratch}")
    message(FATAL_ERROR
      "muhtari_api8_docs_contract: ${name} rejected for the wrong reason: ${_output}")
  endif()
endfunction()

function(assert_hidden_heading_rejected name heading hidden_heading_line
    wrapper_start wrapper_end contradictory_claim expected_reason)
  set(_mutation_root "${_scratch}/${name}")
  copy_document_baseline("${_mutation_root}")
  set(_profile_file "${_mutation_root}/docs/muhtari-profile.md")
  file(READ "${_profile_file}" _profile)
  string(FIND "${_profile}" "${heading}" _heading_start)
  if(_heading_start EQUAL -1)
    file(REMOVE_RECURSE "${_scratch}")
    message(FATAL_ERROR
      "muhtari_api8_docs_contract: ${name} source heading was not found")
  endif()
  string(LENGTH "${heading}" _heading_length)
  math(EXPR _after_heading "${_heading_start} + ${_heading_length}")
  string(SUBSTRING "${_profile}" ${_after_heading} -1 _profile_after_heading)
  string(FIND "${_profile_after_heading}" "${heading}" _duplicate_start)
  if(NOT _duplicate_start EQUAL -1)
    file(REMOVE_RECURSE "${_scratch}")
    message(FATAL_ERROR
      "muhtari_api8_docs_contract: ${name} source heading is not unique")
  endif()
  string(REPLACE "${heading}" "" _profile "${_profile}")
  file(WRITE "${_profile_file}"
    "${_profile}\n${wrapper_start}\n${hidden_heading_line}\n${contradictory_claim}\n${wrapper_end}\n")
  execute_process(
    COMMAND "${CMAKE_COMMAND}" "-DROOT=${_mutation_root}" -P "${_validator}"
    RESULT_VARIABLE _result
    OUTPUT_VARIABLE _stdout
    ERROR_VARIABLE _stderr
  )
  set(_output "${_stdout}${_stderr}")
  if(_result EQUAL 0)
    file(REMOVE_RECURSE "${_scratch}")
    message(FATAL_ERROR
      "muhtari_api8_docs_contract: ${name} hidden heading was accepted")
  endif()
  string(FIND "${_output}" "missing ${expected_reason}" _reason_index)
  if(_reason_index EQUAL -1)
    file(REMOVE_RECURSE "${_scratch}")
    message(FATAL_ERROR
      "muhtari_api8_docs_contract: ${name} rejected for the wrong reason: ${_output}")
  endif()
endfunction()

function(assert_fence_info_line_does_not_close)
  set(_mutation_root "${_scratch}/fence-info-line")
  copy_document_baseline("${_mutation_root}")
  set(_profile_file "${_mutation_root}/docs/muhtari-profile.md")
  file(READ "${_profile_file}" _profile)
  set(_heading "## API 8 `muhtari-ntsc-v2` snapshot qualification")
  string(FIND "${_profile}" "${_heading}" _section_start)
  if(_section_start EQUAL -1)
    file(REMOVE_RECURSE "${_scratch}")
    message(FATAL_ERROR
      "muhtari_api8_docs_contract: API 8 source section was not found")
  endif()
  string(LENGTH "${_heading}" _heading_length)
  math(EXPR _body_start "${_section_start} + ${_heading_length}")
  string(SUBSTRING "${_profile}" ${_body_start} -1 _body)
  string(FIND "${_body}" "\n## " _section_end)
  if(_section_end EQUAL -1)
    file(REMOVE_RECURSE "${_scratch}")
    message(FATAL_ERROR
      "muhtari_api8_docs_contract: API 8 section boundary was not found")
  endif()
  string(SUBSTRING "${_body}" 0 ${_section_end} _section_body)
  set(_api8_section "${_heading}${_section_body}")
  math(EXPR _section_length "${_heading_length} + ${_section_end}")
  math(EXPR _section_after "${_section_start} + ${_section_length}")
  string(SUBSTRING "${_profile}" 0 ${_section_start} _prefix)
  string(SUBSTRING "${_profile}" ${_section_after} -1 _suffix)
  file(WRITE "${_profile_file}"
    "${_prefix}${_suffix}\n```text\n```not-a-close\n${_api8_section}\n```\n")

  execute_process(
    COMMAND "${CMAKE_COMMAND}" "-DROOT=${_mutation_root}" -P "${_validator}"
    RESULT_VARIABLE _result
    OUTPUT_VARIABLE _stdout
    ERROR_VARIABLE _stderr
  )
  set(_output "${_stdout}${_stderr}")
  if(_result EQUAL 0)
    file(REMOVE_RECURSE "${_scratch}")
    message(FATAL_ERROR
      "muhtari_api8_docs_contract: API 8 heading in fence content after info text was accepted")
  endif()
  string(FIND "${_output}" "missing API 8 profile section heading" _reason_index)
  if(_reason_index EQUAL -1)
    file(REMOVE_RECURSE "${_scratch}")
    message(FATAL_ERROR
      "muhtari_api8_docs_contract: fence info-line mutation rejected for the wrong reason: ${_output}")
  endif()
endfunction()

function(assert_indented_h2_ends_scoped_section)
  set(_mutation_root "${_scratch}/indented-h2-section-boundary")
  copy_document_baseline("${_mutation_root}")
  set(_profile_file "${_mutation_root}/docs/muhtari-profile.md")
  file(READ "${_profile_file}" _profile)
  set(_claim "The hosted Ubuntu 24.04 Linux/x86_64 API\n8 route remains pending.")
  string(FIND "${_profile}" "${_claim}" _claim_index)
  if(_claim_index EQUAL -1)
    file(REMOVE_RECURSE "${_scratch}")
    message(FATAL_ERROR
      "muhtari_api8_docs_contract: scoped API 8 claim was not found")
  endif()
  string(REPLACE "${_claim}" "" _profile_without_claim "${_profile}")
  string(REPLACE "\n## Browser execution qualification"
    "\n   ## Relocated claim scope\nThe hosted Ubuntu 24.04 Linux/x86_64 API 8 route remains pending.\n## Browser execution qualification"
    _profile_mutated "${_profile_without_claim}")
  if(_profile_mutated STREQUAL _profile_without_claim)
    file(REMOVE_RECURSE "${_scratch}")
    message(FATAL_ERROR
      "muhtari_api8_docs_contract: browser section boundary was not found")
  endif()
  file(WRITE "${_profile_file}" "${_profile_mutated}")

  execute_process(
    COMMAND "${CMAKE_COMMAND}" "-DROOT=${_mutation_root}" -P "${_validator}"
    RESULT_VARIABLE _result
    OUTPUT_VARIABLE _stdout
    ERROR_VARIABLE _stderr
  )
  set(_output "${_stdout}${_stderr}")
  if(_result EQUAL 0)
    file(REMOVE_RECURSE "${_scratch}")
    message(FATAL_ERROR
      "muhtari_api8_docs_contract: claim after an indented h2 satisfied API 8")
  endif()
  string(FIND "${_output}"
    "missing required Phase 6 claim: The hosted"
    _reason_index)
  if(_reason_index EQUAL -1)
    file(REMOVE_RECURSE "${_scratch}")
    message(FATAL_ERROR
      "muhtari_api8_docs_contract: indented h2 mutation rejected for the wrong reason: ${_output}")
  endif()
endfunction()

function(assert_indented_claims_rejected name indentation)
  set(_mutation_root "${_scratch}/${name}")
  copy_document_baseline("${_mutation_root}")
  set(_profile_file "${_mutation_root}/docs/muhtari-profile.md")
  file(READ "${_profile_file}" _profile)
  set(_heading "## API 8 `muhtari-ntsc-v2` snapshot qualification")
  string(FIND "${_profile}" "${_heading}" _section_start)
  if(_section_start EQUAL -1)
    file(REMOVE_RECURSE "${_scratch}")
    message(FATAL_ERROR
      "muhtari_api8_docs_contract: API 8 source section was not found")
  endif()
  string(LENGTH "${_heading}" _heading_length)
  math(EXPR _body_start "${_section_start} + ${_heading_length}")
  string(SUBSTRING "${_profile}" ${_body_start} -1 _body)
  string(FIND "${_body}" "\n## " _section_end)
  if(_section_end EQUAL -1)
    file(REMOVE_RECURSE "${_scratch}")
    message(FATAL_ERROR
      "muhtari_api8_docs_contract: API 8 section boundary was not found")
  endif()
  string(SUBSTRING "${_body}" 0 ${_section_end} _section_body)
  string(REPLACE "\n" "\n${indentation}" _indented_body "${_section_body}")
  math(EXPR _section_length "${_heading_length} + ${_section_end}")
  math(EXPR _section_after "${_section_start} + ${_section_length}")
  string(SUBSTRING "${_profile}" 0 ${_body_start} _heading_prefix)
  string(SUBSTRING "${_profile}" ${_section_after} -1 _suffix)
  file(WRITE "${_profile_file}"
    "${_heading_prefix}${_indented_body}${_suffix}")

  execute_process(
    COMMAND "${CMAKE_COMMAND}" "-DROOT=${_mutation_root}" -P "${_validator}"
    RESULT_VARIABLE _result
    OUTPUT_VARIABLE _stdout
    ERROR_VARIABLE _stderr
  )
  set(_output "${_stdout}${_stderr}")
  if(_result EQUAL 0)
    file(REMOVE_RECURSE "${_scratch}")
    message(FATAL_ERROR
      "muhtari_api8_docs_contract: required API 8 claims hidden as indented code were accepted")
  endif()
  string(FIND "${_output}"
    "Muhtari API 8 profile section is missing required Phase 6 claim"
    _reason_index)
  if(_reason_index EQUAL -1)
    file(REMOVE_RECURSE "${_scratch}")
    message(FATAL_ERROR
      "muhtari_api8_docs_contract: indented claim mutation rejected for the wrong reason: ${_output}")
  endif()
endfunction()

function(assert_pal_mutation_rejected name relative_path old new expected_reason)
  set(_mutation_root "${_scratch}/${name}")
  copy_document_baseline("${_mutation_root}")
  set(_document_file "${_mutation_root}/${relative_path}")
  file(READ "${_document_file}" _document)
  string(FIND "${_document}" "${old}" _target_start)
  if(_target_start EQUAL -1)
    file(REMOVE_RECURSE "${_scratch}")
    message(FATAL_ERROR
      "muhtari_api8_docs_contract: ${name} mutation target was not found")
  endif()
  string(LENGTH "${old}" _target_length)
  math(EXPR _after_target "${_target_start} + ${_target_length}")
  string(SUBSTRING "${_document}" 0 ${_target_start} _document_prefix)
  string(SUBSTRING "${_document}" ${_after_target} -1 _document_suffix)
  set(_mutated_document "${_document_prefix}${new}${_document_suffix}")
  if(_mutated_document STREQUAL _document)
    file(REMOVE_RECURSE "${_scratch}")
    message(FATAL_ERROR
      "muhtari_api8_docs_contract: ${name} mutation did not change the copied document")
  endif()
  file(WRITE "${_document_file}" "${_mutated_document}")
  execute_process(
    COMMAND "${CMAKE_COMMAND}" "-DROOT=${_mutation_root}" -P "${_validator}"
    RESULT_VARIABLE _result
    OUTPUT_VARIABLE _stdout
    ERROR_VARIABLE _stderr
  )
  set(_output "${_stdout}${_stderr}")
  if(_result EQUAL 0)
    file(REMOVE_RECURSE "${_scratch}")
    message(FATAL_ERROR
      "muhtari_api8_docs_contract: ${name} mutation was accepted")
  endif()
  string(FIND "${_output}" "${expected_reason}" _reason_index)
  if(_reason_index EQUAL -1)
    file(REMOVE_RECURSE "${_scratch}")
    message(FATAL_ERROR
      "muhtari_api8_docs_contract: ${name} rejected for the wrong reason: ${_output}")
  endif()
endfunction()

function(assert_pal_duplicate_heading_rejected)
  set(_mutation_root "${_scratch}/pal-duplicate-heading")
  copy_document_baseline("${_mutation_root}")
  set(_document_file "${_mutation_root}/docs/muhtari-profile.md")
  set(_heading "## API 8 `muhtari-pal-v1` qualification")
  file(APPEND "${_document_file}" "\n${_heading}\n")
  file(READ "${_document_file}" _document_after)
  string(FIND "${_document_after}" "${_heading}" _duplicate_start)
  if(_duplicate_start EQUAL -1)
    file(REMOVE_RECURSE "${_scratch}")
    message(FATAL_ERROR
      "muhtari_api8_docs_contract: duplicate PAL heading mutation did not change the copied document")
  endif()
  execute_process(
    COMMAND "${CMAKE_COMMAND}" "-DROOT=${_mutation_root}" -P "${_validator}"
    RESULT_VARIABLE _result
    OUTPUT_VARIABLE _stdout
    ERROR_VARIABLE _stderr
  )
  set(_output "${_stdout}${_stderr}")
  string(FIND "${_output}" "duplicate API 8 PAL profile section heading" _reason_index)
  if(_result EQUAL 0 OR _reason_index EQUAL -1)
    file(REMOVE_RECURSE "${_scratch}")
    message(FATAL_ERROR
      "muhtari_api8_docs_contract: duplicate PAL heading was accepted or rejected for the wrong reason: ${_output}")
  endif()
endfunction()

function(assert_pal_claim_moved_beyond_next_h2)
  set(_mutation_root "${_scratch}/pal-claim-after-next-h2")
  copy_document_baseline("${_mutation_root}")
  set(_document_file "${_mutation_root}/docs/muhtari-profile.md")
  file(READ "${_document_file}" _document)
  set(_claim "Physical PAL hardware calibration/accuracy and retail-game or\nbroader platform compatibility are unqualified.")
  string(FIND "${_document}" "${_claim}" _claim_start)
  set(_next_heading "## API 8 `muhtari-ntsc-v2` snapshot qualification")
  string(FIND "${_document}" "${_next_heading}" _heading_start)
  if(_claim_start EQUAL -1 OR _heading_start EQUAL -1)
    file(REMOVE_RECURSE "${_scratch}")
    message(FATAL_ERROR
      "muhtari_api8_docs_contract: PAL moved-claim source was not found")
  endif()
  string(LENGTH "${_claim}" _claim_length)
  math(EXPR _claim_after "${_claim_start} + ${_claim_length}")
  string(SUBSTRING "${_document}" 0 ${_claim_start} _prefix)
  string(SUBSTRING "${_document}" ${_claim_after} -1 _suffix)
  set(_without_claim "${_prefix}${_suffix}")
  string(FIND "${_without_claim}" "${_next_heading}" _heading_start)
  string(LENGTH "${_next_heading}" _heading_length)
  math(EXPR _after_heading "${_heading_start} + ${_heading_length}")
  string(SUBSTRING "${_without_claim}" 0 ${_after_heading} _before_next)
  string(SUBSTRING "${_without_claim}" ${_after_heading} -1 _after_next)
  set(_mutated_document "${_before_next}\n${_claim}${_after_next}")
  if(_mutated_document STREQUAL _document)
    file(REMOVE_RECURSE "${_scratch}")
    message(FATAL_ERROR
      "muhtari_api8_docs_contract: PAL moved-claim mutation did not change the copied document")
  endif()
  file(WRITE "${_document_file}" "${_mutated_document}")
  execute_process(
    COMMAND "${CMAKE_COMMAND}" "-DROOT=${_mutation_root}" -P "${_validator}"
    RESULT_VARIABLE _result
    OUTPUT_VARIABLE _stdout
    ERROR_VARIABLE _stderr
  )
  set(_output "${_stdout}${_stderr}")
  string(FIND "${_output}"
    "PAL doc missing claim [hardware-game-scope]"
    _reason_index)
  if(_result EQUAL 0 OR _reason_index EQUAL -1)
    file(REMOVE_RECURSE "${_scratch}")
    message(FATAL_ERROR
      "muhtari_api8_docs_contract: PAL claim beyond the next H2 was accepted or rejected for the wrong reason: ${_output}")
  endif()
endfunction()

assert_duplicate_heading_rejected(api8
  "## API 8 `muhtari-ntsc-v2` snapshot qualification"
  "This duplicate section falsely claims Muhtari v0.11.1."
  "API 8 profile section heading")
assert_duplicate_heading_rejected(browser
  "## Browser execution qualification"
  "This duplicate section falsely claims Muhtari v0.18.1."
  "browser profile section heading")
assert_hidden_heading_rejected(api8-code-fence
  "## API 8 `muhtari-ntsc-v2` snapshot qualification"
  "## API 8 `muhtari-ntsc-v2` snapshot qualification"
  "```text" "```"
  "A hidden code sample falsely claims the complete API 8 route passed."
  "API 8 profile section heading")
assert_hidden_heading_rejected(browser-html-comment
  "## Browser execution qualification"
  "## Browser execution qualification"
  "<!--" "-->"
  "A hidden comment falsely claims the browser uses Muhtari v0.18.1."
  "browser profile section heading")
assert_hidden_heading_rejected(api8-indented-code
  "## API 8 `muhtari-ntsc-v2` snapshot qualification"
  "    ## API 8 `muhtari-ntsc-v2` snapshot qualification"
  "" ""
  "    An indented code sample falsely claims a completed route."
  "API 8 profile section heading")
assert_fence_info_line_does_not_close()
assert_indented_h2_ends_scoped_section()
assert_indented_claims_rejected(indented-claims-spaces "    ")
assert_indented_claims_rejected(indented-claims-tab-stop "   \t")

assert_pal_mutation_rejected(pal-missing-heading "docs/muhtari-profile.md"
  "## API 8 `muhtari-pal-v1` qualification" ""
  "missing API 8 PAL profile section heading")
assert_pal_duplicate_heading_rejected()
assert_pal_mutation_rejected(pal-commented-heading "docs/muhtari-profile.md"
  "## API 8 `muhtari-pal-v1` qualification"
  "<!-- ## API 8 `muhtari-pal-v1` qualification -->"
  "missing API 8 PAL profile section heading")
assert_pal_mutation_rejected(pal-fenced-heading "docs/muhtari-profile.md"
  "## API 8 `muhtari-pal-v1` qualification"
  "```md\n## API 8 `muhtari-pal-v1` qualification\n```"
  "missing API 8 PAL profile section heading")
assert_pal_mutation_rejected(pal-indented-heading "docs/muhtari-profile.md"
  "## API 8 `muhtari-pal-v1` qualification"
  "    ## API 8 `muhtari-pal-v1` qualification"
  "missing API 8 PAL profile section heading")
assert_pal_mutation_rejected(pal-commented-claim "docs/muhtari-profile.md"
  "The first observed interval produces 960 samples"
  "<!-- The first observed interval produces 960 samples -->"
  "PAL doc missing claim [sample-sequence]")
assert_pal_mutation_rejected(pal-fenced-claim "docs/muhtari-profile.md"
  "The first observed interval produces 960 samples, followed\nby 962/961/962/961/962 samples."
  "```text\nThe first observed interval produces 960 samples, followed\nby 962/961/962/961/962 samples.\n```\n"
  "PAL doc missing claim [sample-sequence]")
assert_pal_mutation_rejected(pal-indented-claim "docs/muhtari-profile.md"
  "The first observed interval produces 960 samples, followed"
  "    The first observed interval produces 960 samples, followed"
  "PAL doc missing claim [sample-sequence]")
assert_pal_claim_moved_beyond_next_h2()
assert_pal_mutation_rejected(pal-wrong-core-identity "docs/muhtari-profile.md"
  "a051a3b3e3da1464c92d1e8084465411cb1f228d"
  "0000000000000000000000000000000000000000"
  "PAL doc missing claim [source-commit]")
assert_pal_mutation_rejected(pal-wrong-configuration "docs/muhtari-profile.md"
  "muhtari-pal-joystick-default" "muhtari-pal-gamepad-default"
  "PAL doc missing claim [configuration]")
assert_pal_mutation_rejected(pal-wrong-geometry "docs/muhtari-profile.md"
  "320x292" "320x293"
  "PAL doc missing claim [video-geometry]")
assert_pal_mutation_rejected(pal-wrong-frame-cadence "docs/muhtari-profile.md"
  "962/961/962/961/962 samples" "962/961/962/961/961 samples"
  "PAL doc missing claim [sample-sequence]")
assert_pal_mutation_rejected(pal-wrong-audio-rate "docs/muhtari-profile.md"
  "mono S16 audio at 48,000/1 Hz" "mono S16 audio at 44,100/1 Hz"
  "PAL doc missing claim [audio-format]")
assert_pal_mutation_rejected(pal-missing-pending-limits "docs/muhtari-profile.md"
  "Native Linux/x86_64 and hosted API 8 qualification remain pending"
  "Native Linux/x86_64 and hosted API 8 qualification are not yet available"
  "PAL doc missing claim [pending-platforms]")
assert_pal_mutation_rejected(pal-missing-snapshot-media-limits "docs/muhtari-profile.md"
  "PAL snapshots are unsupported; the PAL play\nconfigurations expose SaveKey media as described above."
  "PAL snapshot support is out of scope for this profile."
  "PAL doc missing claim [unsupported-snapshot-media]")
assert_pal_mutation_rejected(pal-missing-hardware-game-limits "docs/muhtari-profile.md"
  "Physical PAL hardware calibration/accuracy and retail-game or\nbroader platform compatibility are unqualified."
  "Physical PAL hardware and broader compatibility have not been tested."
  "PAL doc missing claim [hardware-game-scope]")
assert_pal_mutation_rejected(pal-missing-pixel-aspect-limit "docs/muhtari-profile.md"
  "No public pixel-aspect-ratio\nclaim is made."
  "Pixel aspect ratio is not discussed."
  "PAL doc missing claim [pixel-aspect-ratio]")
assert_pal_mutation_rejected(pal-overclaims-linux-hosted "docs/muhtari-profile.md"
  "Native Linux/x86_64 and hosted API 8 qualification remain pending"
  "Native Linux/x86_64 and hosted API 8 qualification are verified"
  "PAL doc overclaim [linux-hosted-verified]")
assert_pal_mutation_rejected(pal-overclaims-snapshots-media "docs/muhtari-profile.md"
  "PAL snapshots are unsupported; the PAL play\nconfigurations expose SaveKey media as described above."
  "PAL snapshots and media copy/import are supported."
  "PAL doc overclaim [snapshot-media-supported]")
assert_pal_mutation_rejected(pal-overclaims-hardware "docs/muhtari-profile.md"
  "Physical PAL hardware calibration/accuracy and retail-game or\nbroader platform compatibility are unqualified."
  "Physical PAL hardware is calibrated and accurate."
  "PAL doc overclaim [hardware-calibrated]")
assert_pal_mutation_rejected(pal-overclaims-retail-compatibility "docs/muhtari-profile.md"
  "Physical PAL hardware calibration/accuracy and retail-game or\nbroader platform compatibility are unqualified."
  "Retail-game compatibility is qualified."
  "PAL doc overclaim [retail-game-qualified]")
assert_pal_mutation_rejected(pal-overclaims-platform-compatibility "docs/muhtari-profile.md"
  "Physical PAL hardware calibration/accuracy and retail-game or\nbroader platform compatibility are unqualified."
  "Broader PAL platform compatibility is qualified."
  "PAL doc overclaim [broad-platform-qualified]")
assert_pal_mutation_rejected(pal-overclaims-pixel-aspect "docs/muhtari-profile.md"
  "No public pixel-aspect-ratio\nclaim is made."
  "PAL video has a 4:3 pixel aspect ratio."
  "PAL doc overclaim [pixel-aspect-claimed]")
assert_pal_mutation_rejected(readme-missing-pal-summary "README.md"
  "`muhtari-pal-v1` Atari 7800 sessions"
  "`muhtari-ntsc-v2` Atari 7800 sessions"
  "README PAL summary missing claim [pal-profile]")
assert_pal_mutation_rejected(readme-missing-guide-link "README.md"
  "[Muhtari profile guide](docs/muhtari-profile.md)"
  "[Muhtari profile guide](docs/unsupported-muhtari-profile.md)"
  "README PAL summary missing claim [guide-link]")
assert_pal_mutation_rejected(readme-missing-default-off "README.md"
  "Muhtari remains disabled in the base SDK unless a consumer opts in."
  "Muhtari is enabled in the base SDK by default."
  "README PAL summary missing claim [default-off]")
assert_pal_mutation_rejected(readme-hidden-default-off "README.md"
  "Muhtari remains disabled in the base SDK unless a consumer opts in."
  "<!-- Muhtari remains disabled in the base SDK unless a consumer opts in. -->"
  "README PAL summary missing claim [default-off]")

file(REMOVE_RECURSE "${_scratch}")
message(STATUS
  "muhtari_api8_docs_contract: valid baseline accepted; duplicate, hidden, scoped, claim, and README regressions rejected")
