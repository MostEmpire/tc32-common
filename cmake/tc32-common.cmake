# Settings shared by every TC32 target. Included after project() by each
# project built on tc32-common (a library on its own, or the firmware).
#
# Variables a parent project may set before including this file:
#   TC32_COMPILE_FLAGS_FILE  compiler options, one per line
#                            (default: cmake/compile_flags.txt here)
#
# Provides:
#   TC32_COMPILE_OPTIONS     the options from that file, as a list
#   TC32_RUN                 command prefix that runs a TC32 tool with its
#                            runtime DLLs on PATH (for custom commands)
#   tc32_library()           see below
include_guard(GLOBAL)
include("${CMAKE_CURRENT_LIST_DIR}/environment.cmake")

execute_process(COMMAND "${CMAKE_C_COMPILER}" -dumpversion
                OUTPUT_VARIABLE _tc32_version OUTPUT_STRIP_TRAILING_WHITESPACE)
if(NOT _tc32_version MATCHES "^${TC32_GCC_VERSION}")
  message(FATAL_ERROR "Expected TC32 GCC ${TC32_GCC_VERSION}, found '${_tc32_version}' "
                      "(${CMAKE_C_COMPILER}). See environment.example.txt.")
endif()

# The same options for every unit, and nothing else: no build-type flags,
# whatever CMAKE_BUILD_TYPE says.
if(NOT DEFINED TC32_COMPILE_FLAGS_FILE)
  set(TC32_COMPILE_FLAGS_FILE "${TC32_COMMON_DIR}/cmake/compile_flags.txt")
endif()
file(STRINGS "${TC32_COMPILE_FLAGS_FILE}" _flags)
set(TC32_COMPILE_OPTIONS "")
foreach(_f IN LISTS _flags)
  if(NOT _f MATCHES "^[ \t]*(#|$)")
    string(STRIP "${_f}" _f)
    list(APPEND TC32_COMPILE_OPTIONS "${_f}")
  endif()
endforeach()
foreach(_lang C ASM)
  set(CMAKE_${_lang}_FLAGS "")
  foreach(_cfg DEBUG RELEASE RELWITHDEBINFO MINSIZEREL)
    set(CMAKE_${_lang}_FLAGS_${_cfg} "")
  endforeach()
endforeach()

# Every compiler, archiver and linker call runs with the TC32 runtime DLLs on
# PATH (tools/tc32env.py).
set(TC32_RUN "${PYTHON_EXECUTABLE}" "${TC32_COMMON_DIR}/tools/tc32env.py"
             "--path=${TC32_RUNTIME_DIR}")
set(_launcher "")
foreach(_word IN LISTS TC32_RUN)
  string(APPEND _launcher " \"${_word}\"")
endforeach()
string(STRIP "${_launcher}" _launcher)
set_property(GLOBAL PROPERTY RULE_LAUNCH_COMPILE "${_launcher}")
set_property(GLOBAL PROPERTY RULE_LAUNCH_LINK "${_launcher}")

# Static libraries: a fresh archive with an index, members named after their
# objects (a linker script can refer to them as <archive>:<member>).
set(CMAKE_C_ARCHIVE_CREATE "<CMAKE_AR> rcs <TARGET> <OBJECTS>")
set(CMAKE_C_ARCHIVE_APPEND "<CMAKE_AR> rs <TARGET> <OBJECTS>")
set(CMAKE_C_ARCHIVE_FINISH "")
set(CMAKE_ASM_ARCHIVE_CREATE "${CMAKE_C_ARCHIVE_CREATE}")
set(CMAKE_ASM_ARCHIVE_APPEND "${CMAKE_C_ARCHIVE_APPEND}")
set(CMAKE_ASM_ARCHIVE_FINISH "")

# Executables link with ld directly: no C runtime, no start files; the
# linker script supplies the entry point and the whole memory layout.
set(CMAKE_C_LINK_EXECUTABLE "<CMAKE_LINKER> <LINK_FLAGS> -o <TARGET> <OBJECTS> <LINK_LIBRARIES>")

# tc32_library(<target> <archive name> SOURCES ... INCLUDES ... [PUBLIC_INCLUDES ...])
# A static library compiled with TC32_COMPILE_OPTIONS. INCLUDES is the
# library's own search path, in order; PUBLIC_INCLUDES are the directories a
# user of the library needs (the target's INTERFACE_INCLUDE_DIRECTORIES).
# The archive is <archive name>.a, in the target's binary directory.
function(tc32_library target archive)
  cmake_parse_arguments(L "" "" "SOURCES;INCLUDES;PUBLIC_INCLUDES" ${ARGN})
  add_library(${target} STATIC ${L_SOURCES})
  target_compile_options(${target} PRIVATE ${TC32_COMPILE_OPTIONS})
  target_include_directories(${target} PRIVATE ${L_INCLUDES})
  if(L_PUBLIC_INCLUDES)
    target_include_directories(${target} INTERFACE ${L_PUBLIC_INCLUDES})
  endif()
  set_target_properties(${target} PROPERTIES PREFIX "" OUTPUT_NAME "${archive}" SUFFIX ".a")
endfunction()
