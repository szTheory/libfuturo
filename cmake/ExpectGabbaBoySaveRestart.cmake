if(NOT DEFINED GABBABOY_SESSION_EXE OR GABBABOY_SESSION_EXE STREQUAL "")
  message(FATAL_ERROR
    "gabbaboy_source_save_restart: consumer executable was not provided")
endif()
if(NOT EXISTS "${GABBABOY_SESSION_EXE}")
  message(FATAL_ERROR
    "gabbaboy_source_save_restart: consumer executable is unavailable")
endif()
if(NOT DEFINED GABBABOY_SAVE_TEST_MODE OR GABBABOY_SAVE_TEST_MODE STREQUAL "")
  set(GABBABOY_SAVE_TEST_MODE "restart")
endif()
if(NOT DEFINED GABBABOY_SAVE_TEST_PROFILE OR
   GABBABOY_SAVE_TEST_PROFILE STREQUAL "")
  set(GABBABOY_SAVE_TEST_PROFILE "mbc1")
endif()

if(GABBABOY_SAVE_TEST_PROFILE STREQUAL "cgb-mbc1")
  set(save_fixture_command --emit-cgb-mbc1-battery-fixture)
  set(save_fixture_name generated-cgb-mbc1-battery.gb)
  set(save_fixture_digest
    "650f7d8d7782862ea07db1bcdf0c4c48ca72c096051af3d8ef51f266473d4fc2")
  set(save_writer_command --cgb-mbc1-save-writer)
  set(save_restorer_command --cgb-mbc1-save-restorer)
  set(save_failed_writer_command --cgb-mbc1-save-failed-writer)
  set(save_refusals_command --cgb-mbc1-save-envelope-refusals)
  set(save_writer_marker
    "gabbaboy_source_cgb_mbc1_save_writer: media=gabbaboy-cgb-mbc1-battery-v1 generation=2 payload=exact idempotent=byte-identical")
  set(save_restorer_marker
    "gabbaboy_source_cgb_mbc1_save_restorer: imported=1 continuation=2 import-before-advance=pass retained-record=byte-identical")
  set(save_refusals_marker
    "gabbaboy_source_cgb_mbc1_save_envelope_refusals: mutations=magic,version,truncated,trailing,oversize,payload-digest,content,profile,configuration,foreign-dmg-mbc1,foreign-cgb-mbc5,extent=0,8191,8193 imports=zero previous=exact ack=exact repeated=preserved continuation=literal result=pass")
elseif(GABBABOY_SAVE_TEST_PROFILE STREQUAL "cgb-mbc5")
  set(save_fixture_command --emit-cgb-mbc5-battery-fixture)
  set(save_fixture_name generated-cgb-mbc5-battery.gb)
  set(save_fixture_digest
    "0ae72990f785d63a4f7723edcf6c7c3833c7ffb2c4d1cf72a60c75a393537808")
  set(save_writer_command --cgb-mbc5-save-writer)
  set(save_restorer_command --cgb-mbc5-save-restorer)
  set(save_failed_writer_command --cgb-mbc5-save-failed-writer)
  set(save_refusals_command --cgb-mbc5-save-envelope-refusals)
  set(save_writer_marker
    "gabbaboy_source_cgb_mbc5_save_writer: media=gabbaboy-cgb-mbc5-battery-v1 generation=2 payload=exact idempotent=byte-identical result=pass")
  set(save_restorer_marker
    "gabbaboy_source_cgb_mbc5_save_restorer: imported=1 continuation=2 import-before-advance=pass result=pass")
  set(save_refusals_marker
    "gabbaboy_source_cgb_mbc5_save_envelope_refusals: mutations=magic,version,truncated,trailing,oversize,payload-digest,content,profile,configuration,media,extent imports=zero previous=exact result=pass")
elseif(GABBABOY_SAVE_TEST_PROFILE STREQUAL "mbc5")
  set(save_fixture_command --emit-mbc5-battery-fixture)
  set(save_fixture_name generated-mbc5-battery.gb)
  set(save_fixture_digest
    "912d7a478e61814fee8badcb1429ad2df1c52d8b052bfc2249a81de3501ef197")
  set(save_writer_command --mbc5-save-writer)
  set(save_restorer_command --mbc5-save-restorer)
  set(save_failed_writer_command --mbc5-save-failed-writer)
  set(save_refusals_command --mbc5-save-envelope-refusals)
  set(save_writer_marker
    "gabbaboy_source_mbc5_save_writer: media=gabbaboy-dmg-mbc5-battery-v1 generation=2 payload=exact idempotent=byte-identical result=pass")
  set(save_restorer_marker
    "gabbaboy_source_mbc5_save_restorer: imported=1 continuation=2 import-before-advance=pass result=pass")
  set(save_refusals_marker
    "gabbaboy_source_mbc5_save_envelope_refusals: mutations=magic,version,truncated,trailing,oversize,payload-digest,content,profile,configuration,media,extent imports=zero previous=exact result=pass")
else()
  if(NOT GABBABOY_SAVE_TEST_PROFILE STREQUAL "mbc1")
    message(FATAL_ERROR
      "gabbaboy_source_save_restart: unknown profile '${GABBABOY_SAVE_TEST_PROFILE}'")
  endif()
  set(save_fixture_command --emit-battery-fixture)
  set(save_fixture_name generated-mbc1-battery.gb)
  set(save_fixture_digest
    "6a390ee39a3a8d72d84d924241332e6308aebe32a3b34d489ec44e8ddeb85c1a")
  set(save_writer_command --save-writer)
  set(save_restorer_command --save-restorer)
  set(save_failed_writer_command --save-failed-writer)
  set(save_refusals_command --save-envelope-refusals)
  set(save_writer_marker
    "gabbaboy_source_save_writer: guest-byte=1 generation=2 committed-payload=exact idempotent-commit=byte-identical result=pass")
  set(save_restorer_marker
    "gabbaboy_source_save_restorer: imported-byte=1 continuation=2 import-before-advance=pass")
  set(save_refusals_marker
    "gabbaboy_source_save_envelope_refusals: mutations=magic,version,truncated,trailing,size-overflow,payload-digest,content,profile,configuration,media,extent=0,8191,8193 imports=zero selected=exact native=identity,extent continuation=pass result=pass")
endif()

string(RANDOM LENGTH 16 ALPHABET 0123456789abcdef save_suffix)
set(save_scratch_dir
    "${CMAKE_CURRENT_BINARY_DIR}/gabbaboy-save-${save_suffix}")
if(EXISTS "${save_scratch_dir}")
  message(FATAL_ERROR
    "gabbaboy_source_save_restart: unique scratch directory already exists")
endif()
file(MAKE_DIRECTORY "${save_scratch_dir}")
file(CHMOD "${save_scratch_dir}"
  PERMISSIONS OWNER_READ OWNER_WRITE OWNER_EXECUTE)
if(NOT IS_DIRECTORY "${save_scratch_dir}")
  message(FATAL_ERROR
    "gabbaboy_source_save_restart: could not create scratch directory")
endif()
set(fixture_path "${save_scratch_dir}/${save_fixture_name}")
set(save_work_dir "${save_scratch_dir}/storage")
file(MAKE_DIRECTORY "${save_work_dir}")
file(CHMOD "${save_work_dir}"
  PERMISSIONS OWNER_READ OWNER_WRITE OWNER_EXECUTE)
if(NOT IS_DIRECTORY "${save_work_dir}")
  message(FATAL_ERROR
    "gabbaboy_source_save_restart: could not create storage directory")
endif()
set(save_path "${save_work_dir}/selected.save")
macro(fail_save_test failure_message)
  message(FATAL_ERROR "${failure_message}\nscratch=${save_scratch_dir}")
endmacro()

execute_process(
  COMMAND "${GABBABOY_SESSION_EXE}" "${save_fixture_command}" "${fixture_path}"
  RESULT_VARIABLE fixture_result
  OUTPUT_VARIABLE fixture_stdout
  ERROR_VARIABLE fixture_stderr
  TIMEOUT 10
)
if(NOT "${fixture_result}" STREQUAL "0")
  fail_save_test(
    "gabbaboy_source_save_restart: fixture generation failed with '${fixture_result}'\n${fixture_stdout}\n${fixture_stderr}")
endif()
execute_process(
  COMMAND "${CMAKE_COMMAND}" -E sha256sum "${fixture_path}"
  RESULT_VARIABLE hash_result
  OUTPUT_VARIABLE hash_stdout
  ERROR_VARIABLE hash_stderr
  TIMEOUT 10
)
string(FIND "${hash_stdout}" "${save_fixture_digest}" hash_marker)
if(NOT "${hash_result}" STREQUAL "0" OR hash_marker EQUAL -1)
  fail_save_test(
    "gabbaboy_source_save_restart: generated fixture digest did not match its independent literal\n${hash_stdout}\n${hash_stderr}")
endif()

if(GABBABOY_SAVE_TEST_MODE STREQUAL "oracle-controls")
  if(GABBABOY_SAVE_TEST_PROFILE STREQUAL "cgb-mbc1")
    execute_process(
      COMMAND "${GABBABOY_SESSION_EXE}" "${save_writer_command}" "${save_work_dir}"
      RESULT_VARIABLE positive_writer_result
      OUTPUT_VARIABLE positive_writer_stdout
      ERROR_VARIABLE positive_writer_stderr
      TIMEOUT 20
    )
    set(positive_writer_output
      "${positive_writer_stdout}\n${positive_writer_stderr}")
    string(FIND "${positive_writer_output}" "${save_writer_marker}"
      positive_writer_marker)
    if(NOT "${positive_writer_result}" STREQUAL "0" OR
       positive_writer_marker EQUAL -1)
      fail_save_test(
        "gabbaboy_source_cgb_mbc1_save_oracle_controls: positive writer failed before wrong-oracle controls\n${positive_writer_output}")
    endif()
    execute_process(
      COMMAND "${GABBABOY_SESSION_EXE}" "${save_restorer_command}" "${save_path}"
      RESULT_VARIABLE positive_restorer_result
      OUTPUT_VARIABLE positive_restorer_stdout
      ERROR_VARIABLE positive_restorer_stderr
      TIMEOUT 20
    )
    set(positive_restorer_output
      "${positive_restorer_stdout}\n${positive_restorer_stderr}")
    string(FIND "${positive_restorer_output}" "${save_restorer_marker}"
      positive_restorer_marker)
    if(NOT "${positive_restorer_result}" STREQUAL "0" OR
       positive_restorer_marker EQUAL -1)
      fail_save_test(
        "gabbaboy_source_cgb_mbc1_save_oracle_controls: positive fresh-process restore failed before wrong-oracle controls\n${positive_restorer_output}")
    endif()
    foreach(oracle_kind IN ITEMS progress tail identity)
      execute_process(
        COMMAND "${GABBABOY_SESSION_EXE}"
          --cgb-mbc1-save-oracle-negative "${oracle_kind}"
        RESULT_VARIABLE oracle_result
        OUTPUT_VARIABLE oracle_stdout
        ERROR_VARIABLE oracle_stderr
        TIMEOUT 10
      )
      set(oracle_output "${oracle_stdout}\n${oracle_stderr}")
      string(FIND "${oracle_output}"
        "gabbaboy_cgb_mbc1_save_oracle_mismatch: kind=${oracle_kind}"
        oracle_marker)
      if(NOT "${oracle_result}" STREQUAL "1" OR oracle_marker EQUAL -1)
        fail_save_test(
          "gabbaboy_source_cgb_mbc1_save_oracle_controls: ${oracle_kind} mismatch did not exit ordinarily with its diagnostic\n${oracle_output}")
      endif()
      string(FIND "${oracle_output}"
        "gabbaboy_source_cgb_mbc1_save_oracle_controls:" oracle_success)
      if(NOT oracle_success EQUAL -1)
        fail_save_test(
          "gabbaboy_source_cgb_mbc1_save_oracle_controls: ${oracle_kind} mismatch emitted a success marker\n${oracle_output}")
      endif()
    endforeach()
    execute_process(
      COMMAND "${GABBABOY_SESSION_EXE}"
        --cgb-mbc1-save-envelope-refusals-fail "${save_path}"
      RESULT_VARIABLE helper_result
      OUTPUT_VARIABLE helper_stdout
      ERROR_VARIABLE helper_stderr
      TIMEOUT 20
    )
    set(helper_output "${helper_stdout}\n${helper_stderr}")
    string(FIND "${helper_output}"
      "gabbaboy_cgb_mbc1_save_refusal_injection: kind=selected-record result=forced-failure"
      helper_marker)
    string(FIND "${helper_output}" "${save_refusals_marker}"
      helper_success)
    if(NOT "${helper_result}" STREQUAL "1" OR helper_marker EQUAL -1 OR
       NOT helper_success EQUAL -1)
      fail_save_test(
        "gabbaboy_source_cgb_mbc1_save_oracle_controls: refusal-helper mismatch was not an ordinary failure without a success marker\n${helper_output}")
    endif()
    file(REMOVE_RECURSE "${save_scratch_dir}")
    message(STATUS
      "gabbaboy_source_cgb_mbc1_save_oracle_controls: positive=writer,restorer wrong=progress,tail,identity ordinary-mismatch=1 refusal-helper-failure=selected-record result=pass")
    return()
  elseif(GABBABOY_SAVE_TEST_PROFILE STREQUAL "cgb-mbc5")
    execute_process(
      COMMAND "${GABBABOY_SESSION_EXE}" "${save_writer_command}" "${save_work_dir}"
      RESULT_VARIABLE positive_writer_result
      OUTPUT_VARIABLE positive_writer_stdout
      ERROR_VARIABLE positive_writer_stderr
      TIMEOUT 20
    )
    set(positive_writer_output
      "${positive_writer_stdout}\n${positive_writer_stderr}")
    string(FIND "${positive_writer_output}" "${save_writer_marker}"
      positive_writer_marker)
    if(NOT "${positive_writer_result}" STREQUAL "0" OR
       positive_writer_marker EQUAL -1)
      fail_save_test(
        "gabbaboy_source_cgb_mbc5_save_oracle_controls: positive writer failed before wrong-oracle controls\n${positive_writer_output}")
    endif()
    execute_process(
      COMMAND "${GABBABOY_SESSION_EXE}" "${save_restorer_command}" "${save_path}"
      RESULT_VARIABLE positive_restorer_result
      OUTPUT_VARIABLE positive_restorer_stdout
      ERROR_VARIABLE positive_restorer_stderr
      TIMEOUT 20
    )
    set(positive_restorer_output
      "${positive_restorer_stdout}\n${positive_restorer_stderr}")
    string(FIND "${positive_restorer_output}" "${save_restorer_marker}"
      positive_restorer_marker)
    if(NOT "${positive_restorer_result}" STREQUAL "0" OR
       positive_restorer_marker EQUAL -1)
      fail_save_test(
        "gabbaboy_source_cgb_mbc5_save_oracle_controls: positive fresh-process restore failed before wrong-oracle controls\n${positive_restorer_output}")
    endif()
    foreach(oracle_kind IN ITEMS progress tail identity)
      execute_process(
        COMMAND "${GABBABOY_SESSION_EXE}"
          --cgb-mbc5-save-oracle-negative "${oracle_kind}"
        RESULT_VARIABLE oracle_result
        OUTPUT_VARIABLE oracle_stdout
        ERROR_VARIABLE oracle_stderr
        TIMEOUT 10
      )
      set(oracle_output "${oracle_stdout}\n${oracle_stderr}")
      string(FIND "${oracle_output}"
        "gabbaboy_cgb_mbc5_save_oracle_mismatch: kind=${oracle_kind}"
        oracle_marker)
      if(NOT "${oracle_result}" STREQUAL "1" OR oracle_marker EQUAL -1)
        fail_save_test(
          "gabbaboy_source_cgb_mbc5_save_oracle_controls: ${oracle_kind} mismatch did not exit ordinarily with its diagnostic\n${oracle_output}")
      endif()
      string(FIND "${oracle_output}"
        "gabbaboy_source_cgb_mbc5_save_oracle_controls:" oracle_success)
      if(NOT oracle_success EQUAL -1)
        fail_save_test(
          "gabbaboy_source_cgb_mbc5_save_oracle_controls: ${oracle_kind} mismatch emitted a success marker\n${oracle_output}")
      endif()
    endforeach()
    foreach(helper_kind IN ITEMS replacement-matrix copy-import)
      if(helper_kind STREQUAL "replacement-matrix")
        set(helper_command --cgb-mbc5-admission-fail)
        set(helper_marker
          "gabbaboy_cgb_mbc5_admission_injection: kind=replacement-matrix result=forced-failure")
        set(helper_success
          "gabbaboy_source_cgb_mbc5_admission:")
      else()
        set(helper_command --cgb-mbc5-refusals-fail)
        set(helper_marker
          "gabbaboy_cgb_mbc5_refusal_injection: kind=copy-import result=forced-failure")
        set(helper_success
          "gabbaboy_source_cgb_mbc5_refusals:")
      endif()
      execute_process(
        COMMAND "${GABBABOY_SESSION_EXE}" "${helper_command}" "${helper_kind}"
        RESULT_VARIABLE helper_result
        OUTPUT_VARIABLE helper_stdout
        ERROR_VARIABLE helper_stderr
        TIMEOUT 20
      )
      set(helper_output "${helper_stdout}\n${helper_stderr}")
      string(FIND "${helper_output}" "${helper_marker}" helper_marker_index)
      if(NOT "${helper_result}" STREQUAL "1" OR
         helper_marker_index EQUAL -1)
        fail_save_test(
          "gabbaboy_source_cgb_mbc5_save_oracle_controls: ${helper_kind} helper failure was not returned as an ordinary failure\n${helper_output}")
      endif()
      string(FIND "${helper_output}" "${helper_success}" helper_success_index)
      if(NOT helper_success_index EQUAL -1)
        fail_save_test(
          "gabbaboy_source_cgb_mbc5_save_oracle_controls: ${helper_kind} helper failure emitted a success marker\n${helper_output}")
      endif()
    endforeach()
    file(REMOVE_RECURSE "${save_scratch_dir}")
    message(STATUS
      "gabbaboy_source_cgb_mbc5_save_oracle_controls: positive=writer,restorer wrong=progress,tail,identity ordinary-mismatch=1 refusal-helper-failures=copy-import,replacement-matrix result=pass")
    return()
  elseif(NOT GABBABOY_SAVE_TEST_PROFILE STREQUAL "mbc5")
    fail_save_test("gabbaboy_source_mbc5_save_oracle_controls: MBC5 profile is required")
  endif()
  foreach(oracle_kind IN ITEMS progress tail identity)
    execute_process(
      COMMAND "${GABBABOY_SESSION_EXE}" --mbc5-save-oracle-negative "${oracle_kind}"
      RESULT_VARIABLE oracle_result
      OUTPUT_VARIABLE oracle_stdout
      ERROR_VARIABLE oracle_stderr
      TIMEOUT 10
    )
    set(oracle_output "${oracle_stdout}\n${oracle_stderr}")
    string(FIND "${oracle_output}"
      "gabbaboy_mbc5_save_oracle_mismatch: kind=${oracle_kind}"
      oracle_marker)
    if(NOT "${oracle_result}" STREQUAL "1" OR oracle_marker EQUAL -1)
      fail_save_test(
        "gabbaboy_source_mbc5_save_oracle_controls: ${oracle_kind} mismatch was not detected\n${oracle_output}")
    endif()
  endforeach()
  file(REMOVE_RECURSE "${save_scratch_dir}")
  message(STATUS
    "gabbaboy_source_mbc5_save_oracle_controls: literal=full-span wrong=progress,tail,identity ordinary-mismatch=1 result=pass")
  return()
endif()

execute_process(
  COMMAND "${GABBABOY_SESSION_EXE}" "${save_writer_command}" "${save_work_dir}"
  RESULT_VARIABLE writer_result
  OUTPUT_VARIABLE writer_stdout
  ERROR_VARIABLE writer_stderr
  TIMEOUT 20
)
set(writer_output "${writer_stdout}\n${writer_stderr}")
string(FIND "${writer_output}" "${save_writer_marker}" writer_marker)
if(NOT "${writer_result}" STREQUAL "0" OR writer_marker EQUAL -1)
  fail_save_test(
    "gabbaboy_source_save_restart: successful writer or exact acknowledgment marker failed\n${writer_output}")
endif()
if(GABBABOY_SAVE_TEST_PROFILE STREQUAL "mbc5" OR
   GABBABOY_SAVE_TEST_PROFILE STREQUAL "cgb-mbc5" OR
   GABBABOY_SAVE_TEST_PROFILE STREQUAL "cgb-mbc1")
  if(GABBABOY_SAVE_TEST_PROFILE STREQUAL "cgb-mbc5")
    set(save_writer_prefix "gabbaboy_source_cgb_mbc5_save_writer")
  elseif(GABBABOY_SAVE_TEST_PROFILE STREQUAL "cgb-mbc1")
    set(save_writer_prefix "gabbaboy_source_cgb_mbc1_save_writer")
  else()
    set(save_writer_prefix "gabbaboy_source_mbc5_save_writer")
  endif()
  string(REGEX MATCH
    "${save_writer_prefix}:[^\r\n]*pid=([0-9]+)"
    writer_pid_match "${writer_output}")
  set(writer_pid "${CMAKE_MATCH_1}")
  if(writer_pid_match STREQUAL "" OR writer_pid STREQUAL "")
    fail_save_test(
      "gabbaboy_source_mbc5_save_restart: writer process identity was missing\n${writer_output}")
  endif()
endif()

if(GABBABOY_SAVE_TEST_MODE STREQUAL "refusals")
  execute_process(
    COMMAND "${GABBABOY_SESSION_EXE}" "${save_refusals_command}" "${save_path}"
    RESULT_VARIABLE refusal_result
    OUTPUT_VARIABLE refusal_stdout
    ERROR_VARIABLE refusal_stderr
    TIMEOUT 20
  )
  set(refusal_output "${refusal_stdout}\n${refusal_stderr}")
  string(FIND "${refusal_output}" "${save_refusals_marker}" refusal_marker)
  if(NOT "${refusal_result}" STREQUAL "0" OR refusal_marker EQUAL -1)
    fail_save_test(
      "gabbaboy_source_save_envelope_refusals: malformed-envelope assertion failed\n${refusal_output}")
  endif()
elseif(NOT GABBABOY_SAVE_TEST_MODE STREQUAL "restart" AND
       NOT GABBABOY_SAVE_TEST_MODE STREQUAL "recovery")
  fail_save_test(
    "gabbaboy_source_save_restart: unknown test mode '${GABBABOY_SAVE_TEST_MODE}'")
endif()

execute_process(
  COMMAND "${GABBABOY_SESSION_EXE}" "${save_restorer_command}" "${save_path}"
  RESULT_VARIABLE restorer_result
  OUTPUT_VARIABLE restorer_stdout
  ERROR_VARIABLE restorer_stderr
  TIMEOUT 20
)
set(restorer_output "${restorer_stdout}\n${restorer_stderr}")
string(FIND "${restorer_output}" "${save_restorer_marker}" restorer_marker)
if(NOT "${restorer_result}" STREQUAL "0" OR restorer_marker EQUAL -1)
  fail_save_test(
    "gabbaboy_source_save_restart: distinct restorer did not recover the committed checkpoint\n${restorer_output}")
endif()
if(GABBABOY_SAVE_TEST_PROFILE STREQUAL "mbc5" OR
   GABBABOY_SAVE_TEST_PROFILE STREQUAL "cgb-mbc5" OR
   GABBABOY_SAVE_TEST_PROFILE STREQUAL "cgb-mbc1")
  if(GABBABOY_SAVE_TEST_PROFILE STREQUAL "cgb-mbc5")
    set(save_restorer_prefix "gabbaboy_source_cgb_mbc5_save_restorer")
  elseif(GABBABOY_SAVE_TEST_PROFILE STREQUAL "cgb-mbc1")
    set(save_restorer_prefix "gabbaboy_source_cgb_mbc1_save_restorer")
  else()
    set(save_restorer_prefix "gabbaboy_source_mbc5_save_restorer")
  endif()
  string(REGEX MATCH
    "${save_restorer_prefix}:[^\r\n]*pid=([0-9]+)"
    restorer_pid_match "${restorer_output}")
  set(restorer_pid "${CMAKE_MATCH_1}")
  if(restorer_pid_match STREQUAL "" OR restorer_pid STREQUAL "" OR
     writer_pid STREQUAL restorer_pid)
    fail_save_test(
      "gabbaboy_source_mbc5_save_restart: writer/restorer process identities were missing or equal\n${writer_output}\n${restorer_output}")
  endif()
endif()

if((GABBABOY_SAVE_TEST_PROFILE STREQUAL "mbc1" AND
    GABBABOY_SAVE_TEST_MODE STREQUAL "refusals") OR
   (GABBABOY_SAVE_TEST_PROFILE STREQUAL "mbc5" AND
    GABBABOY_SAVE_TEST_MODE STREQUAL "restart") OR
   (GABBABOY_SAVE_TEST_PROFILE STREQUAL "cgb-mbc5" AND
    GABBABOY_SAVE_TEST_MODE STREQUAL "recovery") OR
   (GABBABOY_SAVE_TEST_PROFILE STREQUAL "cgb-mbc1" AND
    GABBABOY_SAVE_TEST_MODE STREQUAL "recovery"))
  execute_process(
    COMMAND "${GABBABOY_SESSION_EXE}" "${save_failed_writer_command}" "${save_path}"
    RESULT_VARIABLE failure_result
    OUTPUT_VARIABLE failure_stdout
    ERROR_VARIABLE failure_stderr
    TIMEOUT 20
  )
  set(failure_output "${failure_stdout}\n${failure_stderr}")
  if(GABBABOY_SAVE_TEST_PROFILE STREQUAL "mbc1")
    set(failure_marker_text
      "gabbaboy_source_save_failure_writer: prefix-write=failed-before-rename previous-envelope=exact previous-ack=exact stage-cleanup=pass result=pass")
  elseif(GABBABOY_SAVE_TEST_PROFILE STREQUAL "cgb-mbc5")
    set(failure_marker_text
      "gabbaboy_source_cgb_mbc5_save_failure: pre-rename=failed previous-envelope=exact previous-ack=exact stage-cleanup=pass fresh-restore=pending result=pass")
  elseif(GABBABOY_SAVE_TEST_PROFILE STREQUAL "cgb-mbc1")
    set(failure_marker_text
      "gabbaboy_source_cgb_mbc1_save_failure: pre-rename=failed previous-envelope=exact previous-ack=exact stage-cleanup=pass fresh-restore=pending")
  else()
    set(failure_marker_text
      "gabbaboy_source_mbc5_save_failure: pre-rename=failed previous-envelope=exact previous-ack=exact stage-cleanup=pass fresh-restore=pending result=pass")
  endif()
  string(FIND "${failure_output}" "${failure_marker_text}" failure_marker)
  if(NOT "${failure_result}" STREQUAL "0" OR failure_marker EQUAL -1)
    fail_save_test(
      "gabbaboy_source_save_envelope_refusals: failed replacement did not preserve the prior commit\n${failure_output}")
  endif()

  execute_process(
    COMMAND "${GABBABOY_SESSION_EXE}" "${save_restorer_command}" "${save_path}"
    RESULT_VARIABLE recovery_result
    OUTPUT_VARIABLE recovery_stdout
    ERROR_VARIABLE recovery_stderr
    TIMEOUT 20
  )
  set(recovery_output "${recovery_stdout}\n${recovery_stderr}")
  string(FIND "${recovery_output}" "${save_restorer_marker}" recovery_marker)
  if(NOT "${recovery_result}" STREQUAL "0" OR recovery_marker EQUAL -1)
    fail_save_test(
      "gabbaboy_source_save_envelope_refusals: fresh recovery process did not restore the previous commit\n${recovery_output}")
  endif()
  if(GABBABOY_SAVE_TEST_PROFILE STREQUAL "mbc5" OR
     GABBABOY_SAVE_TEST_PROFILE STREQUAL "cgb-mbc5" OR
     GABBABOY_SAVE_TEST_PROFILE STREQUAL "cgb-mbc1")
    if(GABBABOY_SAVE_TEST_PROFILE STREQUAL "cgb-mbc5")
      set(failure_prefix "gabbaboy_source_cgb_mbc5_save_failure")
      set(recovery_prefix "gabbaboy_source_cgb_mbc5_save_restorer")
    elseif(GABBABOY_SAVE_TEST_PROFILE STREQUAL "cgb-mbc1")
      set(failure_prefix "gabbaboy_source_cgb_mbc1_save_failure")
      set(recovery_prefix "gabbaboy_source_cgb_mbc1_save_restorer")
    else()
      set(failure_prefix "gabbaboy_source_mbc5_save_failure")
      set(recovery_prefix "gabbaboy_source_mbc5_save_restorer")
    endif()
    string(REGEX MATCH
      "${failure_prefix}:[^\r\n]*pid=([0-9]+)"
      failure_pid_match "${failure_output}")
    set(failure_pid "${CMAKE_MATCH_1}")
    string(REGEX MATCH
      "${recovery_prefix}:[^\r\n]*pid=([0-9]+)"
      recovery_pid_match "${recovery_output}")
    set(recovery_pid "${CMAKE_MATCH_1}")
    if(failure_pid_match STREQUAL "" OR recovery_pid_match STREQUAL "" OR
       failure_pid STREQUAL recovery_pid OR
       failure_pid STREQUAL writer_pid OR
       recovery_pid STREQUAL writer_pid OR
       failure_pid STREQUAL restorer_pid OR
       recovery_pid STREQUAL restorer_pid)
      fail_save_test(
        "gabbaboy_source_save_recovery: writer, failed writer and recovery process identities were missing or not distinct\n${writer_output}\n${failure_output}\n${recovery_output}")
    endif()
  endif()
endif()

file(REMOVE_RECURSE "${save_scratch_dir}")
if(GABBABOY_SAVE_TEST_PROFILE STREQUAL "mbc1")
  if(GABBABOY_SAVE_TEST_MODE STREQUAL "restart")
    message(STATUS
      "gabbaboy_source_save_restart: fixture-digest=sha256:${save_fixture_digest} writer-restorer=distinct-process import-before-advance=pass idempotent=byte-identical result=pass")
  else()
    message(STATUS "${save_refusals_marker}")
    if(GABBABOY_SAVE_TEST_MODE STREQUAL "refusals")
      message(STATUS "${failure_marker_text}")
      message(STATUS
        "gabbaboy_source_save_recovery: fresh-restorer=imported-byte-1,continuation-2 import-before-advance=pass result=pass")
    endif()
  endif()
elseif(GABBABOY_SAVE_TEST_PROFILE STREQUAL "cgb-mbc5")
  if(GABBABOY_SAVE_TEST_MODE STREQUAL "restart")
    message(STATUS
      "gabbaboy_source_cgb_mbc5_save_restart: fixture-digest=sha256:${save_fixture_digest} writer-pid=${writer_pid} restorer-pid=${restorer_pid} writer-restorer=distinct-process import-before-advance=pass idempotent=byte-identical result=pass")
  elseif(GABBABOY_SAVE_TEST_MODE STREQUAL "refusals")
    message(STATUS "${save_refusals_marker}")
  elseif(GABBABOY_SAVE_TEST_MODE STREQUAL "recovery")
    message(STATUS
      "gabbaboy_source_cgb_mbc5_save_failure: pre-rename=failed previous-envelope=exact previous-ack=exact stage-cleanup=pass fresh-restore=pass result=pass")
    message(STATUS
      "gabbaboy_source_cgb_mbc5_save_recovery: writer-pid=${writer_pid} first-restorer-pid=${restorer_pid} failed-writer-pid=${failure_pid} recovery-pid=${recovery_pid} processes=distinct previous-envelope=exact previous-ack=exact stage-cleanup=pass import-before-advance=pass result=pass")
  endif()
elseif(GABBABOY_SAVE_TEST_PROFILE STREQUAL "cgb-mbc1")
  if(GABBABOY_SAVE_TEST_MODE STREQUAL "restart")
    message(STATUS
      "gabbaboy_source_cgb_mbc1_save_restart: fixture-digest=sha256:${save_fixture_digest} writer-pid=${writer_pid} restorer-pid=${restorer_pid} writer-restorer=distinct-process import-before-advance=pass retained-record=byte-identical idempotent=byte-identical result=pass")
  elseif(GABBABOY_SAVE_TEST_MODE STREQUAL "refusals")
    message(STATUS "${save_refusals_marker}")
  elseif(GABBABOY_SAVE_TEST_MODE STREQUAL "recovery")
    message(STATUS
      "gabbaboy_source_cgb_mbc1_save_failure: pre-rename=failed previous-envelope=exact previous-ack=exact stage-cleanup=pass fresh-restore=pass result=pass")
    message(STATUS
      "gabbaboy_source_cgb_mbc1_save_recovery: writer-pid=${writer_pid} first-restorer-pid=${restorer_pid} failed-writer-pid=${failure_pid} recovery-pid=${recovery_pid} processes=distinct previous-envelope=exact previous-ack=exact stage-cleanup=pass import-before-advance=pass retained-record=byte-identical result=pass")
  endif()
else()
  if(GABBABOY_SAVE_TEST_MODE STREQUAL "restart")
    message(STATUS
      "gabbaboy_source_mbc5_save_failure: pre-rename=failed previous-envelope=exact previous-ack=exact stage-cleanup=pass fresh-restore=pass result=pass")
    message(STATUS
      "gabbaboy_source_mbc5_save_restart: fixture-digest=sha256:${save_fixture_digest} writer-pid=${writer_pid} restorer-pid=${restorer_pid} writer-restorer=distinct-process import-before-advance=pass idempotent=byte-identical result=pass")
    message(STATUS
      "gabbaboy_source_mbc5_save_restart_result: fixture-digest=sha256:${save_fixture_digest} writer-restorer=distinct-process import-before-advance=pass idempotent=byte-identical result=pass")
  else()
    message(STATUS "${save_refusals_marker}")
  endif()
endif()
