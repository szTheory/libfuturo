if(NOT DEFINED EXECUTABLE OR NOT EXISTS "${EXECUTABLE}")
  message(FATAL_ERROR "Genewhip SRAM restart: consumer executable is missing")
endif()

set(_fixture_sha256
  "4087e3a1063bc4d89d8460813cb76f7de7471e6afda5d0b8d71a87507134d243")
set(_payload_hash_a
  "3c7b080d0c92bc61573a030bb5758a54412ea0453d080bd0901641e3d7b86a55")
set(_payload_hash_b
  "3b35dcdfde21271e4d6ffc80d1ba49e245a0725a90a01dd24ef9cb9bc10d04bd")
set(_payload_hash_c
  "4c6c90be14b67918945e356ecf71f3fcc7d71c6e9a99e1c8f0c78a304fde390b")
set(_temp_base "$ENV{TMPDIR}")
if(_temp_base STREQUAL "")
  set(_temp_base "/tmp")
endif()
string(RANDOM LENGTH 12 ALPHABET 0123456789abcdef _run_id)
set(_work "${_temp_base}/libfuturo-genewhip-sram-${_run_id}")
if(EXISTS "${_work}")
  message(FATAL_ERROR "Genewhip SRAM restart: scratch collision")
endif()
file(MAKE_DIRECTORY "${_work}")
file(WRITE "${_work}/.libfuturo-phase27-owned" "task-owned\n")
set(_record_a "${_work}/A.record")
set(_record_b "${_work}/B.record")
set(_record_c "${_work}/C.record")
set(_record_no_import "${_work}/no-import.record")
string(TIMESTAMP _started "%s" UTC)
math(EXPR _deadline "${_started} + 30")

function(fail reason)
  if(EXISTS "${_work}/.libfuturo-phase27-owned")
    file(REMOVE_RECURSE "${_work}")
  endif()
  message(FATAL_ERROR "Genewhip SRAM restart: ${reason}")
endfunction()

function(child_timeout role out)
  string(TIMESTAMP _now "%s" UTC)
  math(EXPR _timeout "${_deadline} - ${_now}")
  if(_timeout LESS_EQUAL 0)
    fail("30-second deadline exhausted before ${role} child")
  endif()
  if(_timeout GREATER 10)
    set(_timeout 10)
  endif()
  set("${out}" "${_timeout}" PARENT_SCOPE)
endfunction()

function(run_child role input_path output_path)
  child_timeout("${role}" _timeout)
  execute_process(
    COMMAND "${EXECUTABLE}" --child "${role}" "${input_path}" "${output_path}"
    RESULT_VARIABLE _status
    OUTPUT_VARIABLE _stdout
    ERROR_VARIABLE _stderr
    TIMEOUT "${_timeout}")
  if(NOT _status STREQUAL "0")
    fail("${role} child failed (status=${_status}): ${_stdout}${_stderr}")
  endif()
  if(NOT _stdout MATCHES
      "genewhip_sram_child: role=${role} pid=([0-9]+) prior=([0-9a-f]+) old=([0-9a-f]+) new=([0-9a-f]+) old_rgb=([0-9a-f]+) new_rgb=([0-9a-f]+) generation=([0-9]+) bytes=8192 rom_sha256=([0-9a-f]+) payload_sha256=([0-9a-f]+) result=pass")
    fail("${role} child omitted its identity, guest and output markers: ${_stdout}${_stderr}")
  endif()
  set(CHILD_PID "${CMAKE_MATCH_1}" PARENT_SCOPE)
  set(CHILD_PRIOR "${CMAKE_MATCH_2}" PARENT_SCOPE)
  set(CHILD_OLD "${CMAKE_MATCH_3}" PARENT_SCOPE)
  set(CHILD_NEW "${CMAKE_MATCH_4}" PARENT_SCOPE)
  set(CHILD_OLD_RGB "${CMAKE_MATCH_5}" PARENT_SCOPE)
  set(CHILD_NEW_RGB "${CMAKE_MATCH_6}" PARENT_SCOPE)
  set(CHILD_GENERATION "${CMAKE_MATCH_7}" PARENT_SCOPE)
  set(CHILD_ROM_SHA "${CMAKE_MATCH_8}" PARENT_SCOPE)
  set(CHILD_PAYLOAD_SHA "${CMAKE_MATCH_9}" PARENT_SCOPE)
  message(STATUS "${_stdout}")
endfunction()

function(check_record path expected_payload_sha expected_full_sha)
  if(NOT EXISTS "${path}")
    fail("missing complete ${path} record")
  endif()
  file(SIZE "${path}" _size)
  file(SHA256 "${path}" _sha)
  if(NOT _size EQUAL 8376 OR
     NOT _sha STREQUAL expected_full_sha)
    fail("record size or full-record digest differs: ${path} bytes=${_size} sha256=${_sha}")
  endif()
  set(RECORD_SHA "${_sha}" PARENT_SCOPE)
  set(RECORD_PAYLOAD_SHA "${expected_payload_sha}" PARENT_SCOPE)
endfunction()

set(_pids "")
run_child(A "-" "${_record_a}")
set(_pid_a "${CHILD_PID}")
set(_rom_sha "${CHILD_ROM_SHA}")
if(NOT _rom_sha STREQUAL _fixture_sha256 OR
   NOT CHILD_PRIOR STREQUAL "0000" OR NOT CHILD_OLD STREQUAL "0000" OR
   NOT CHILD_NEW STREQUAL "0001" OR NOT CHILD_OLD_RGB STREQUAL "000000" OR
   NOT CHILD_NEW_RGB STREQUAL "310000" OR
   NOT CHILD_PAYLOAD_SHA STREQUAL _payload_hash_a OR
   NOT CHILD_GENERATION STREQUAL "1")
  fail("A did not establish the fresh SRAM continuation")
endif()
list(APPEND _pids "${CHILD_PID}")

run_child(B "${_record_a}" "${_record_b}")
set(_pid_b "${CHILD_PID}")
if(NOT CHILD_ROM_SHA STREQUAL _rom_sha OR NOT CHILD_PRIOR STREQUAL "0001" OR
   NOT CHILD_OLD STREQUAL "0001" OR NOT CHILD_NEW STREQUAL "0002" OR
   NOT CHILD_OLD_RGB STREQUAL "310000" OR
   NOT CHILD_NEW_RGB STREQUAL "570000" OR
   NOT CHILD_PAYLOAD_SHA STREQUAL _payload_hash_b OR
   NOT CHILD_GENERATION STREQUAL "1")
  fail("B did not continue from the exact A record")
endif()
list(FIND _pids "${CHILD_PID}" _duplicate_pid)
if(NOT _duplicate_pid EQUAL -1)
  fail("B reused a child process identity")
endif()
list(APPEND _pids "${CHILD_PID}")

run_child(C "${_record_b}" "${_record_c}")
set(_pid_c "${CHILD_PID}")
if(NOT CHILD_ROM_SHA STREQUAL _rom_sha OR NOT CHILD_PRIOR STREQUAL "0002" OR
   NOT CHILD_OLD STREQUAL "0002" OR NOT CHILD_NEW STREQUAL "0003" OR
   NOT CHILD_OLD_RGB STREQUAL "570000" OR
   NOT CHILD_NEW_RGB STREQUAL "770000" OR
   NOT CHILD_PAYLOAD_SHA STREQUAL _payload_hash_c OR
   NOT CHILD_GENERATION STREQUAL "1")
  fail("C did not continue from the exact B record")
endif()
list(FIND _pids "${CHILD_PID}" _duplicate_pid)
if(NOT _duplicate_pid EQUAL -1)
  fail("C reused a child process identity")
endif()
list(APPEND _pids "${CHILD_PID}")

run_child(no-import "-" "${_record_no_import}")
if(NOT CHILD_ROM_SHA STREQUAL _rom_sha OR NOT CHILD_PRIOR STREQUAL "0000" OR
   NOT CHILD_OLD STREQUAL "0000" OR NOT CHILD_NEW STREQUAL "0001" OR
   NOT CHILD_PAYLOAD_SHA STREQUAL _payload_hash_a)
  fail("no-import control did not remain at the fresh guest result")
endif()
list(FIND _pids "${CHILD_PID}" _duplicate_pid)
if(NOT _duplicate_pid EQUAL -1)
  fail("no-import control reused a child process identity")
endif()
list(APPEND _pids "${CHILD_PID}")

child_timeout(wrong-rom _timeout)
execute_process(
  COMMAND "${EXECUTABLE}" --wrong-rom "${_record_a}"
  RESULT_VARIABLE _wrong_status
  OUTPUT_VARIABLE _wrong_stdout
  ERROR_VARIABLE _wrong_stderr
  TIMEOUT "${_timeout}")
if(NOT _wrong_status STREQUAL "0" OR
   NOT _wrong_stdout MATCHES
     "genewhip_sram_wrong_rom: pid=([0-9]+) record=refused-before-import rom_sha256=([0-9a-f]+) pre_import=zero generation_before=0 post_guest=0001 generation_after=1 result=pass")
  fail("wrong-ROM child did not refuse before import: ${_wrong_stdout}${_wrong_stderr}")
endif()
set(_wrong_pid "${CMAKE_MATCH_1}")
set(_wrong_rom_sha "${CMAKE_MATCH_2}")
if(_wrong_rom_sha STREQUAL _rom_sha)
  fail("wrong-ROM control retained the original content identity")
endif()
list(FIND _pids "${_wrong_pid}" _duplicate_pid)
if(NOT _duplicate_pid EQUAL -1)
  fail("wrong-ROM control reused a child process identity")
endif()
list(APPEND _pids "${_wrong_pid}")
message(STATUS "${_wrong_stdout}")

child_timeout(linear-record _timeout)
execute_process(
  COMMAND "${EXECUTABLE}" --linear-record "${_record_a}"
  RESULT_VARIABLE _linear_status
  OUTPUT_VARIABLE _linear_stdout
  ERROR_VARIABLE _linear_stderr
  TIMEOUT "${_timeout}")
if(NOT _linear_status STREQUAL "0" OR
   NOT _linear_stdout MATCHES
     "genewhip_sram_linear_record: pid=([0-9]+) record=explicit-sram8k selected=linear import=unsupported copy=unsupported outputs=preserved result=pass")
  fail("linear configuration accepted or changed the SRAM record: ${_linear_stdout}${_linear_stderr}")
endif()
set(_linear_pid "${CMAKE_MATCH_1}")
list(FIND _pids "${_linear_pid}" _duplicate_pid)
if(NOT _duplicate_pid EQUAL -1)
  fail("linear-record control reused a child process identity")
endif()
list(APPEND _pids "${_linear_pid}")
message(STATUS "${_linear_stdout}")

check_record("${_record_a}" "${_payload_hash_a}"
  "4b9e072b2276ac6ba175d541614744b085dda6eae56d646bd29410206e29cc6c")
check_record("${_record_b}" "${_payload_hash_b}"
  "00d88cc3b092805492877339dff66bfa170046d9cb5ddeb0de53b6724df5fdbf")
check_record("${_record_c}" "${_payload_hash_c}"
  "e5353223846ff285a228e52d04f19e8e056cfaed12e6534e45e08bd85b598842")
check_record("${_record_no_import}" "${_payload_hash_a}"
  "4b9e072b2276ac6ba175d541614744b085dda6eae56d646bd29410206e29cc6c")
if(NOT RECORD_PAYLOAD_SHA STREQUAL _payload_hash_a)
  fail("no-import full output digest differs")
endif()

string(TIMESTAMP _finished "%s" UTC)
math(EXPR _elapsed_seconds "${_finished} - ${_started}")
if(_elapsed_seconds GREATER 30 OR NOT _pids)
  fail("fresh-process restart exceeded its bound or omitted child identities")
endif()
file(REMOVE_RECURSE "${_work}")
if(EXISTS "${_work}")
  message(FATAL_ERROR "Genewhip SRAM restart: task scratch cleanup failed")
endif()
message(STATUS
  "genewhip_sram_source: fixture=sha256:${_fixture_sha256} bytes=8192 "
  "children=A,B,C,no-import,wrong-rom,linear-record unique-pids=pass "
  "records=exact-full-length-and-digests continuation=0001,0002,0003 "
  "wrong-rom=pre-import-refusal linear-record=unsupported result=pass")
