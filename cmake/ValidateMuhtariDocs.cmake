cmake_minimum_required(VERSION 3.25)

if(NOT DEFINED ROOT OR ROOT STREQUAL "")
  set(ROOT "${CMAKE_CURRENT_LIST_DIR}/..")
endif()
get_filename_component(_root "${ROOT}" REALPATH)

set(_contract_path "${_root}/docs/contract.md")
set(_profile_path "${_root}/docs/muhtari-profile.md")
set(_fixture_path "${_root}/docs/muhtari-save-fixture.md")
set(_snapshot_fixture_path "${_root}/docs/muhtari-snapshot-fixture.md")
set(_readme_path "${_root}/README.md")
foreach(_path IN ITEMS "${_contract_path}" "${_profile_path}" "${_fixture_path}"
    "${_snapshot_fixture_path}" "${_readme_path}")
  if(NOT EXISTS "${_path}" OR IS_DIRECTORY "${_path}")
    message(FATAL_ERROR "Muhtari documentation input is missing: ${_path}")
  endif()
endforeach()

file(READ "${_contract_path}" _contract)
file(READ "${_profile_path}" _profile)
file(READ "${_fixture_path}" _fixture)
file(READ "${_profile_path}" _profile_raw)
file(READ "${_snapshot_fixture_path}" _snapshot_fixture)
file(READ "${_readme_path}" _readme_raw)
string(REPLACE "\r" "" _profile_raw "${_profile_raw}")

function(remove_html_comments document output)
  set(_remaining "${document}")
  set(_visible "")
  while(TRUE)
    string(FIND "${_remaining}" "<!--" _comment_start)
    if(_comment_start EQUAL -1)
      string(APPEND _visible "${_remaining}")
      break()
    endif()

    if(_comment_start GREATER 0)
      string(SUBSTRING "${_remaining}" 0 ${_comment_start} _prefix)
      string(APPEND _visible "${_prefix}")
    endif()
    string(SUBSTRING "${_remaining}" ${_comment_start} -1 _comment_tail)
    string(FIND "${_comment_tail}" "-->" _comment_close)
    if(_comment_close EQUAL -1)
      set(_comment "${_comment_tail}")
      set(_remaining "")
    else()
      math(EXPR _comment_length "${_comment_close} + 3")
      string(SUBSTRING "${_comment_tail}" 0 ${_comment_length} _comment)
      math(EXPR _remaining_start "${_comment_start} + ${_comment_length}")
      string(SUBSTRING "${_remaining}" ${_remaining_start} -1 _remaining)
    endif()
    string(REGEX REPLACE "[^\n]" " " _comment_spacing "${_comment}")
    string(APPEND _visible "${_comment_spacing}")
  endwhile()
  set("${output}" "${_visible}" PARENT_SCOPE)
endfunction()

function(markdown_strip_leading_spaces line output_text output_indent)
  string(LENGTH "${line}" _line_length)
  set(_indent 0)
  while(_indent LESS _line_length)
    string(SUBSTRING "${line}" ${_indent} 1 _character)
    if(NOT _character STREQUAL " ")
      break()
    endif()
    math(EXPR _indent "${_indent} + 1")
  endwhile()

  if(_indent EQUAL _line_length)
    set(_unindented "")
  elseif(_indent EQUAL 0)
    set(_unindented "${line}")
  else()
    string(SUBSTRING "${line}" ${_indent} -1 _unindented)
  endif()
  set("${output_text}" "${_unindented}" PARENT_SCOPE)
  set("${output_indent}" "${_indent}" PARENT_SCOPE)
endfunction()

function(markdown_fence_marker line output_character output_length)
  markdown_strip_leading_spaces("${line}" _unindented _indent)
  string(LENGTH "${_unindented}" _unindented_length)
  if(_indent GREATER 3 OR _unindented_length LESS 3)
    set("${output_character}" "" PARENT_SCOPE)
    set("${output_length}" 0 PARENT_SCOPE)
    return()
  endif()

  string(SUBSTRING "${_unindented}" 0 1 _character)
  if(NOT _character STREQUAL "`" AND NOT _character STREQUAL "~")
    set("${output_character}" "" PARENT_SCOPE)
    set("${output_length}" 0 PARENT_SCOPE)
    return()
  endif()

  set(_run_length 0)
  while(_run_length LESS _unindented_length)
    string(SUBSTRING "${_unindented}" ${_run_length} 1 _run_character)
    if(NOT _run_character STREQUAL _character)
      break()
    endif()
    math(EXPR _run_length "${_run_length} + 1")
  endwhile()
  if(_run_length LESS 3)
    set(_character "")
    set(_run_length 0)
  endif()
  set("${output_character}" "${_character}" PARENT_SCOPE)
  set("${output_length}" "${_run_length}" PARENT_SCOPE)
endfunction()

function(markdown_fence_closes line expected_character minimum_length output)
  set(_closes FALSE)
  markdown_strip_leading_spaces("${line}" _unindented _indent)
  string(LENGTH "${_unindented}" _unindented_length)
  if(_indent GREATER 3 OR _unindented_length LESS minimum_length)
    set("${output}" FALSE PARENT_SCOPE)
    return()
  endif()

  string(SUBSTRING "${_unindented}" 0 1 _character)
  if(NOT _character STREQUAL "${expected_character}")
    set("${output}" FALSE PARENT_SCOPE)
    return()
  endif()
  set(_run_length 0)
  while(_run_length LESS _unindented_length)
    string(SUBSTRING "${_unindented}" ${_run_length} 1 _run_character)
    if(NOT _run_character STREQUAL "${expected_character}")
      break()
    endif()
    math(EXPR _run_length "${_run_length} + 1")
  endwhile()
  if(_run_length LESS minimum_length)
    set("${output}" FALSE PARENT_SCOPE)
    return()
  endif()

  string(SUBSTRING "${_unindented}" ${_run_length} -1 _closing_suffix)
  string(STRIP "${_closing_suffix}" _closing_suffix)
  if(_closing_suffix STREQUAL "")
    set(_closes TRUE)
  endif()
  set("${output}" "${_closes}" PARENT_SCOPE)
endfunction()

function(markdown_is_indented_code line output)
  string(LENGTH "${line}" _line_length)
  set(_index 0)
  set(_indent_columns 0)
  while(_index LESS _line_length)
    string(SUBSTRING "${line}" ${_index} 1 _character)
    if(_character STREQUAL " ")
      math(EXPR _indent_columns "${_indent_columns} + 1")
    elseif(_character STREQUAL "\t")
      math(EXPR _tab_offset "${_indent_columns} % 4")
      math(EXPR _tab_width "4 - ${_tab_offset}")
      math(EXPR _indent_columns "${_indent_columns} + ${_tab_width}")
    else()
      break()
    endif()
    math(EXPR _index "${_index} + 1")
    if(_indent_columns GREATER_EQUAL 4)
      break()
    endif()
  endwhile()
  if(_indent_columns GREATER_EQUAL 4)
    set("${output}" TRUE PARENT_SCOPE)
  else()
    set("${output}" FALSE PARENT_SCOPE)
  endif()
endfunction()

function(strip_nonrendered_markdown document output)
  remove_html_comments("${document}" _without_comments)
  set(_remaining "${_without_comments}")
  set(_rendered "")
  set(_inside_fence FALSE)
  set(_fence_character "")
  set(_fence_length 0)
  while(TRUE)
    string(FIND "${_remaining}" "\n" _newline)
    if(_newline EQUAL -1)
      set(_line "${_remaining}")
      set(_has_newline FALSE)
    else()
      string(SUBSTRING "${_remaining}" 0 ${_newline} _line)
      math(EXPR _next_line "${_newline} + 1")
      string(SUBSTRING "${_remaining}" ${_next_line} -1 _remaining)
      set(_has_newline TRUE)
    endif()

    markdown_fence_marker("${_line}" _line_fence_character _line_fence_length)
    if(_inside_fence)
      markdown_fence_closes("${_line}" "${_fence_character}"
        "${_fence_length}" _is_closing_fence)
      if(_is_closing_fence)
        set(_inside_fence FALSE)
        set(_fence_character "")
        set(_fence_length 0)
      endif()
    elseif(NOT _line_fence_character STREQUAL "")
      set(_inside_fence TRUE)
      set(_fence_character "${_line_fence_character}")
      set(_fence_length "${_line_fence_length}")
    else()
      markdown_is_indented_code("${_line}" _is_indented_code)
      if(NOT _is_indented_code)
        string(APPEND _rendered "${_line}")
      endif()
    endif()

    if(_has_newline)
      string(APPEND _rendered "\n")
    else()
      break()
    endif()
  endwhile()
  set("${output}" "${_rendered}" PARENT_SCOPE)
endfunction()

strip_nonrendered_markdown("${_profile_raw}" _profile_rendered)
strip_nonrendered_markdown("${_readme_raw}" _readme_rendered)
set(_profile "${_profile_rendered}")
set(_readme "${_readme_rendered}")
foreach(_document_variable IN ITEMS _contract _profile _fixture _snapshot_fixture _readme)
  string(REPLACE "\r" "" _normalized_document "${${_document_variable}}")
  string(REPLACE "\n" " " _normalized_document "${_normalized_document}")
  set("${_document_variable}" "${_normalized_document}")
endforeach()

function(require_unique_heading document heading description output_position)
  set(_remaining "${document}")
  set(_line_start 0)
  set(_found_position -1)
  set(_heading_count 0)
  while(TRUE)
    string(FIND "${_remaining}" "\n" _newline)
    if(_newline EQUAL -1)
      set(_line "${_remaining}")
      set(_has_newline FALSE)
    else()
      string(SUBSTRING "${_remaining}" 0 ${_newline} _line)
      math(EXPR _next_line "${_newline} + 1")
      string(SUBSTRING "${_remaining}" ${_next_line} -1 _remaining)
      set(_has_newline TRUE)
    endif()

    markdown_strip_leading_spaces("${_line}" _unindented_line _indent)
    if(_indent LESS_EQUAL 3 AND _unindented_line STREQUAL "${heading}")
      math(EXPR _heading_count "${_heading_count} + 1")
      if(_found_position EQUAL -1)
        math(EXPR _found_position "${_line_start} + ${_indent}")
      endif()
    endif()

    if(_has_newline)
      math(EXPR _line_start "${_line_start} + ${_newline} + 1")
    else()
      break()
    endif()
  endwhile()

  if(_heading_count EQUAL 0)
    message(FATAL_ERROR "Muhtari documentation is missing ${description}")
  endif()
  if(_heading_count GREATER 1)
    message(FATAL_ERROR "Muhtari documentation contains duplicate ${description}")
  endif()
  set("${output_position}" "${_found_position}" PARENT_SCOPE)
endfunction()

function(markdown_truncate_at_next_h2 document output)
  set(_remaining "${document}")
  set(_line_start 0)
  set(_section_end -1)
  while(TRUE)
    string(FIND "${_remaining}" "\n" _newline)
    if(_newline EQUAL -1)
      set(_line "${_remaining}")
      set(_has_newline FALSE)
    else()
      string(SUBSTRING "${_remaining}" 0 ${_newline} _line)
      math(EXPR _next_line "${_newline} + 1")
      string(SUBSTRING "${_remaining}" ${_next_line} -1 _remaining)
      set(_has_newline TRUE)
    endif()

    markdown_strip_leading_spaces("${_line}" _unindented_line _indent)
    string(FIND "${_unindented_line}" "## " _h2_start)
    if(_indent LESS_EQUAL 3 AND _h2_start EQUAL 0)
      set(_section_end "${_line_start}")
      break()
    endif()

    if(_has_newline)
      math(EXPR _line_start "${_line_start} + ${_newline} + 1")
    else()
      break()
    endif()
  endwhile()

  if(_section_end EQUAL -1)
    set(_section "${document}")
  else()
    string(SUBSTRING "${document}" 0 ${_section_end} _section)
  endif()
  set("${output}" "${_section}" PARENT_SCOPE)
endfunction()

set(_api8_profile_heading "## API 8 `muhtari-ntsc-v2` snapshot qualification")
require_unique_heading("${_profile_rendered}" "${_api8_profile_heading}"
  "API 8 profile section heading" _api8_profile_start)
if(_api8_profile_start EQUAL -1)
  message(FATAL_ERROR
    "Muhtari API 8 documentation contract is missing the scoped profile section")
endif()
string(LENGTH "${_api8_profile_heading}" _api8_profile_heading_length)
math(EXPR _api8_profile_body_start
  "${_api8_profile_start} + ${_api8_profile_heading_length}")
string(SUBSTRING "${_profile_rendered}" ${_api8_profile_body_start} -1
  _api8_profile_body)
markdown_truncate_at_next_h2("${_api8_profile_body}" _api8_profile_section)
string(REPLACE "\r" "" _api8_profile_section "${_api8_profile_section}")
string(REPLACE "\n" " " _api8_profile_section "${_api8_profile_section}")

set(_api8_pal_profile_heading "## API 8 `muhtari-pal-v1` qualification")
require_unique_heading("${_profile_rendered}" "${_api8_pal_profile_heading}"
  "API 8 PAL profile section heading" _api8_pal_profile_start)
if(_api8_pal_profile_start EQUAL -1)
  message(FATAL_ERROR
    "Muhtari API 8 PAL documentation is missing its scoped profile section")
endif()
string(LENGTH "${_api8_pal_profile_heading}" _api8_pal_profile_heading_length)
math(EXPR _api8_pal_profile_body_start
  "${_api8_pal_profile_start} + ${_api8_pal_profile_heading_length}")
string(SUBSTRING "${_profile_rendered}" ${_api8_pal_profile_body_start} -1
  _api8_pal_profile_body)
markdown_truncate_at_next_h2("${_api8_pal_profile_body}"
  _api8_pal_profile_section)
string(REPLACE "\r" "" _api8_pal_profile_section
  "${_api8_pal_profile_section}")
string(REPLACE "\n" " " _api8_pal_profile_section
  "${_api8_pal_profile_section}")

set(_browser_profile_heading "## Browser execution qualification")
require_unique_heading("${_profile_rendered}" "${_browser_profile_heading}"
  "browser profile section heading" _browser_profile_start)
if(_browser_profile_start EQUAL -1)
  message(FATAL_ERROR
    "Muhtari browser documentation contract is missing its scoped section")
endif()
string(LENGTH "${_browser_profile_heading}" _browser_profile_heading_length)
math(EXPR _browser_profile_body_start
  "${_browser_profile_start} + ${_browser_profile_heading_length}")
string(SUBSTRING "${_profile_rendered}" ${_browser_profile_body_start} -1
  _browser_profile_body)
markdown_truncate_at_next_h2("${_browser_profile_body}" _browser_profile_section)
string(REPLACE "\r" "" _browser_profile_section
  "${_browser_profile_section}")
string(REPLACE "\n" " " _browser_profile_section
  "${_browser_profile_section}")

function(require_phrase document_name document phrase)
  string(FIND "${document}" "${phrase}" _index)
  if(_index EQUAL -1)
    message(FATAL_ERROR "${document_name} is missing required Phase 6 claim: ${phrase}")
  endif()
endfunction()

function(reject_phrase document_name document phrase)
  string(FIND "${document}" "${phrase}" _index)
  if(NOT _index EQUAL -1)
    message(FATAL_ERROR "${document_name} contains a contradictory or out-of-scope claim: ${phrase}")
  endif()
endfunction()

function(require_pal_phrase claim_id phrase)
  string(FIND "${_api8_pal_profile_section}" "${phrase}" _index)
  if(_index EQUAL -1)
    message(FATAL_ERROR "PAL doc missing claim [${claim_id}]")
  endif()
endfunction()

function(reject_pal_phrase claim_id phrase)
  string(FIND "${_api8_pal_profile_section}" "${phrase}" _index)
  if(NOT _index EQUAL -1)
    message(FATAL_ERROR "PAL doc overclaim [${claim_id}]")
  endif()
endfunction()

function(require_readme_pal_phrase claim_id phrase)
  string(FIND "${_readme}" "${phrase}" _index)
  if(_index EQUAL -1)
    message(FATAL_ERROR "README PAL summary missing claim [${claim_id}]")
  endif()
endfunction()

set(_contract_claims
  "muhtari-battery-v1"
  "caller-owned bytes"
  "does not expose or"
  "retain Muhtari's native media pointer"
  "loaded-content digest and effective configuration"
  "content and configuration"
  "exact loaded extent"
  "successful load and before the first positive guest advance"
  "A rejected"
  "active media span unchanged"
  "not a durable acknowledgment"
)
foreach(_claim IN LISTS _contract_claims)
  require_phrase("docs/contract.md" "${_contract}" "${_claim}")
endforeach()

set(_profile_claims
  "muhtari-ntsc-joystick-default"
  "muhtari-ntsc-battery-diagnostic"
  "NULL` or `muhtari-ntsc-joystick-default"
  "other well-formed IDs return `LF_UNSUPPORTED`"
  "0x3F3F3"
  "0xF1"
  "| `NULL` or `muhtari-ntsc-joystick-default` | `0x3F3F3` |"
  "| `muhtari-ntsc-battery-diagnostic` | `0xF1` |"
  "bit 16 is the global console Reset switch"
  "Console Reset, Select, Pause and the left and right difficulty switches are"
  "The API 8 play configurations accept all five"
  "`muhtari-ntsc-proline` configuration still accepts Reset and Select but not"
  "The battery diagnostic and the API 8 PAL"
  "Button 1 is physical right fire and Button 2 is physical left fire"
  "two-button ProLine on both ports"
  "historical name"
  "The separate API 8 NTSC battery diagnostic uses input mask `0xF1`; its PAL"
  "profile retains the two-port joystick input mask `0xF1F1`. Neither API 8 path"
  "advertises or accepts Reset, Select, or Button 2."
  "Input mask (default configuration)"
  "Input mask (battery diagnostic configuration)"
  "port 1 uses Button 1/2 at bits 8/9"
  "two-button ProLine on both ports, HSC off, expansion off"
  "joystick on Muhtari port 1 (libfuturo input port 0), HSC plus SaveKey on Muhtari port 2"
  "LF_CAP_IN_MEMORY_MEDIA_COPY"
  "media_extent_bytes=0"
  "34,816 bytes"
  "2,048 HSC bytes followed by 32,768"
  "muhtari-battery-v1"
  "content digest, effective configuration, media identity, exact"
  "exposes or retains the native Muhtari media pointer"
  "after successful load and before the first positive guest advance"
  "not a host revision or durable acknowledgment"
  "historical configuration ID"
  "local macOS arm64"
  "muhtari-ntsc-play"
  "muhtari-pal-play"
  "muhtari-ntsc-play-savekey"
  "muhtari-pal-play-savekey"
  "0x001F00F3"
  "32,768"
  "The SaveKey payload is the trailing 32,768 bytes"
)
foreach(_claim IN LISTS _profile_claims)
  require_phrase("docs/muhtari-profile.md" "${_profile}" "${_claim}")
endforeach()
reject_phrase("docs/muhtari-profile.md" "${_profile}"
  "Both Muhtari configurations support media copy/import")
reject_phrase("docs/muhtari-profile.md" "${_profile}"
  "battery diagnostic exposes two joysticks")
reject_phrase("docs/muhtari-profile.md" "${_profile}"
  "power-loss safe")
reject_phrase("docs/muhtari-profile.md" "${_profile}"
  "multi-writer safe")
reject_phrase("docs/muhtari-profile.md" "${_profile}"
  "battery recovery or joystick evidence from the separate Phase 6 fixture has not been run")

set(_fixture_claims
  "d5fd241e3f4d701d73867cc2e465c56a6fe6793d"
  "4642ded6d026f456acf798a43efb081b76987018"
  "10f5bc279d8147b3348e102ca9f7e4dc496dd31b5099adb2ef64320e987fb4d4"
  "MIT"
  "16,512 bytes"
  "muhtari-ntsc-battery-diagnostic"
  "muhtari-battery-v1"
  "34,816 bytes"
  "muhtari_save_oracle.h"
  "The offset derivation is source-derived from the exact pinned diagnostic and layout documentation."
  "The installed consumer verified the full 34,816-byte aggregate at both the 1/1 and 2/2 checkpoints."
  "1/1"
  "2/2"
  "0x0100"
  "0x6800"
  "temporary file in the destination directory"
  "before rename"
  "prior committed file and its"
  "host acknowledgment remain byte-for-byte unchanged"
  "temporary file is removed"
  "distinct fresh process"
  "ordinary rename commit point"
  "does not establish power-loss or OS-crash"
  "post-rename failure recovery"
  "damaged-storage repair"
  "multi-writer"
  "generalized interruption or retry guarantees"
  "local macOS arm64"
  "four separate invocations"
  "installed libfuturo and Muhtari archives"
)
foreach(_claim IN LISTS _fixture_claims)
  require_phrase("docs/muhtari-save-fixture.md" "${_fixture}" "${_claim}")
endforeach()
reject_phrase("docs/muhtari-save-fixture.md" "${_fixture}"
  "power-loss durability is proven")
reject_phrase("docs/muhtari-save-fixture.md" "${_fixture}"
  "until the installed consumer executes")
reject_phrase("docs/muhtari-save-fixture.md" "${_fixture}"
  "multi-writer behavior is supported")

# Keep API 8 checks scoped to its own profile section and generated fixture;
# the API 7 profile and its historical fixture retain their separate rules.
set(_api8_profile_claims
  "released Muhtari v0.18.1 at source commit"
  "a051a3b3e3da1464c92d1e8084465411cb1f228d"
  "API revision 8, ABI revision 1, behavior revision 8, and native state format 1"
  "existing project-generated HSC/SaveKey fixture"
  "muhtari-ntsc-battery-diagnostic"
  "effective options `none`"
  "16,512 A78 bytes with SHA-256"
  "136cbead3da4bde24ea23acf36eb8daacced88074bbe021888aa4e17d987195e"
  "34,816 bytes"
  "Ubuntu 24.04 Linux/x86_64"
  "separate macOS arm64 API 8 route"
  "source-build consumer and relocated installed consumer are separate results"
  "The API 7/default-off macOS regression remains separate"
  "`./scripts/check.sh`"
  "The canonical complete API 8 command is `./scripts/check-muhtari-api8.sh` without arguments."
  "A `--focus` run samples only a subset and cannot qualify the route."
  "The complete v0.12.0 source-build and relocated-installed API 8 routes passed on macOS arm64 at LibFuturo commit `079499f3a506f26fcb3a38e16e08ff252e174b19`; the API 7/default-off macOS regression also passed at that commit."
  "The hosted Ubuntu 24.04 Linux/x86_64 API 8 route remains pending."
  "A local Docker run used linux/amd64 emulation on an ARM host and is not native Linux qualification."
  "LIBFUTURO_MUHTARI_API_REVISION=8"
  "explicit diagnostic configuration"
  "Snapshot capability, size, capture, and restore are unsupported for the API 7 profile"
  "libfuturo_MUHTARI_API_REVISION"
  "muhtari_SOURCE_REVISION"
  "Each source-build and relocated-installed consumer must capture R2 after frame 2"
  "R2 after frame 2"
  "aggregate offset 2051"
  "frame 3"
  "B compares media generation only with its own pre-restore value"
  "pre-rename failure"
  "exact R2/R3 video, audio, and full-span battery oracles"
  "Qualification is limited to this released core, profile, configuration, generated fixture"
  "It does not qualify other Linux architectures"
  "operating systems, profiles, cores"
  "cross-build snapshot portability"
  "physical hardware, browser runtimes, or releases"
  "It does not cover crash or abrupt-exit recovery"
  "`fsync` or power-loss durability"
  "uncertain post-rename recovery"
  "checkpoint authentication"
  "without sandboxing or crash isolation"
)
foreach(_claim IN LISTS _api8_profile_claims)
  require_phrase("Muhtari API 8 profile section" "${_api8_profile_section}"
    "${_claim}")
endforeach()
reject_phrase("Muhtari API 8 profile section" "${_api8_profile_section}"
  "Muhtari v0.11.1")
reject_phrase("Muhtari API 8 profile section" "${_api8_profile_section}"
  "d58f125297c4d63a7a8108112a5eafff6f53a76a")

set(_api8_pal_profile_claims
  "released-source|released Muhtari v0.18.1 at source commit"
  "source-commit|a051a3b3e3da1464c92d1e8084465411cb1f228d"
  "api-revisions|API revision 8, ABI revision 1, behavior revision 8, and native state format 1"
  "profile-id|profile ID is `muhtari-pal-v1`"
  "configuration|effective configuration is `muhtari-pal-joystick-default`"
  "default-profile|API 8 NTSC remains the default selection"
  "video-geometry|320x292 INDEX8 video at 3,546,894/71,051 frames per second"
  "audio-format|mono S16 audio at 48,000/1 Hz"
  "audio-capacity|audio capacity is 962 samples per call"
  "sample-sequence|first observed interval produces 960 samples, followed by 962/961/962/961/962 samples"
  "generated-fixture|project-generated A78 diagnostic described in the [Muhtari session fixture record](muhtari-session-fixture.md)"
  "shared-consumer|[`muhtari_pal.c`](../tests/installed-consumer/muhtari_pal.c)"
  "literal-oracle|[`muhtari_pal_oracle.h`](../tests/installed-consumer/muhtari_pal_oracle.h)"
  "source-installed-routes|same public consumer/oracle runs through source-build and relocated installed consumers"
  "separate-oracle|No PAL output hashes are borrowed from the NTSC snapshot oracle"
  "local-platform|PAL is verified on macOS arm64 through source-build and relocated installed consumers"
  "pending-platforms|Native Linux/x86_64 and hosted API 8 qualification remain pending"
  "source-ref-gate|the exact-source/ref/workflow gate"
  "unsupported-snapshot-media|PAL snapshots are unsupported"
  "hardware-game-scope|Physical PAL hardware calibration/accuracy and retail-game or broader platform compatibility are unqualified"
  "pixel-aspect-ratio|No public pixel-aspect-ratio claim is made"
  "ntsc-snapshot-scope|specific to `muhtari-ntsc-v2` and `muhtari-ntsc-battery-diagnostic`"
  "pal-snapshot-exclusion|it does not qualify PAL snapshots"
)
set(_api8_pal_forbidden_claims
  "linux-hosted-verified|Native Linux/x86_64 and hosted API 8 qualification are verified"
  "linux-hosted-passed|Native Linux/x86_64 and hosted API 8 qualification passed"
  "snapshots-supported|PAL snapshots are supported"
  "media-copy-supported|PAL media copy/import are supported"
  "snapshot-media-supported|PAL snapshots and media copy/import are supported"
  "hardware-calibrated|Physical PAL hardware is calibrated and accurate"
  "retail-game-qualified|Retail-game compatibility is qualified"
  "broad-platform-qualified|Broader PAL platform compatibility is qualified"
  "pixel-aspect-claimed|PAL video has a 4:3 pixel aspect ratio"
)
foreach(_claim IN LISTS _api8_pal_forbidden_claims)
  string(REPLACE "|" ";" _claim_parts "${_claim}")
  list(GET _claim_parts 0 _claim_id)
  list(GET _claim_parts 1 _claim_phrase)
  reject_pal_phrase("${_claim_id}" "${_claim_phrase}")
endforeach()

foreach(_claim IN LISTS _api8_pal_profile_claims)
  string(REPLACE "|" ";" _claim_parts "${_claim}")
  list(GET _claim_parts 0 _claim_id)
  list(GET _claim_parts 1 _claim_phrase)
  require_pal_phrase("${_claim_id}" "${_claim_phrase}")
endforeach()

foreach(_claim IN ITEMS
    "pal-profile|explicitly selected `muhtari-pal-v1` Atari 7800 sessions"
    "guide-link|[Muhtari profile guide](docs/muhtari-profile.md)"
    "default-off|Muhtari remains disabled in the base SDK unless a consumer opts in")
  string(REPLACE "|" ";" _claim_parts "${_claim}")
  list(GET _claim_parts 0 _claim_id)
  list(GET _claim_parts 1 _claim_phrase)
  require_readme_pal_phrase("${_claim_id}" "${_claim_phrase}")
endforeach()

set(_browser_profile_claims
  "Muhtari v0.11.1"
  "d58f125297c4d63a7a8108112a5eafff6f53a76a"
  "API 8 / ABI 1 / behavior 6"
  "The `host-saves` scenario separately uses"
)
foreach(_claim IN LISTS _browser_profile_claims)
  require_phrase("Muhtari browser profile section" "${_browser_profile_section}"
    "${_claim}")
endforeach()
reject_phrase("Muhtari browser profile section" "${_browser_profile_section}"
  "Muhtari v0.18.1")
reject_phrase("Muhtari browser profile section" "${_browser_profile_section}"
  "a051a3b3e3da1464c92d1e8084465411cb1f228d")

set(_api8_contract_claims
  "API 8 Muhtari exception"
  "profile `muhtari-ntsc-v2`"
  "exact LibFuturo and Muhtari builds"
  "explicit configuration ID"
  "loaded-content digest, and exact extents"
  "aggregate offset 2051"
  "publishes"
  "full media span, local generation"
  "host owns checkpoint/save paths"
  "controlled pre-rename failure"
  "not authenticity"
  "uncertain post-rename recovery"
)
foreach(_claim IN LISTS _api8_contract_claims)
  require_phrase("docs/contract.md" "${_contract}" "${_claim}")
endforeach()

set(_api8_fixture_claims
  "tests/installed-consumer/muhtari_snapshot_fixture.h"
  "16,512 bytes"
  "136cbead3da4bde24ea23acf36eb8daacced88074bbe021888aa4e17d987195e"
  "34,816 bytes"
  "R2 after frame 2 with the SaveKey page pending"
  "The pending page then publishes"
  "0x5A"
  "muhtari_api8_source_fresh_process"
  "muhtari_api8_installed_fresh_process"
  "checksum-valid native semantic-invalid state"
  "selected R3"
  "pre-rename save replacement failure"
  "they do not establish crash, abrupt-exit"
  "stable API/ABI/native state format"
)
foreach(_claim IN LISTS _api8_fixture_claims)
  require_phrase("docs/muhtari-snapshot-fixture.md" "${_snapshot_fixture}"
    "${_claim}")
endforeach()

message(STATUS
  "muhtari_documentation_contract: selectors, topology, media ownership, fixture provenance, pre-rename boundary, and recovery limits verified")
message(STATUS
  "muhtari_api8_documentation_contract: exact profile, fixture, pending-page route, host custody, and limits verified")
message(STATUS
  "muhtari_api8_pal_documentation_contract: exact released profile, output, scoped targets, and explicit limits verified")
