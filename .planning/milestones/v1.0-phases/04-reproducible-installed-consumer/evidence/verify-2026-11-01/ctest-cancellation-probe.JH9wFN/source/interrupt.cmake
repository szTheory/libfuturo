file(WRITE "${START_MARKER}" "started\n")
execute_process(COMMAND "${CMAKE_COMMAND}" -E sleep 3)
