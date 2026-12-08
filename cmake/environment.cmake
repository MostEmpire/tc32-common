# Machine-specific settings: where the TC32 toolchain and Python are.
#
# Each setting is taken from the first of these that has it:
#   1. a CMake variable (-DNAME=VALUE);
#   2. an environment variable of the same name;
#   3. the environment file: TC32_ENVIRONMENT_FILE if set, otherwise
#      environment.txt in the top-level source directory, if it exists
#      (see environment.example.txt in this repository).
#
# The file is read again at every configure run, so an edit takes effect
# without deleting the build directory. The values are passed on to the
# compiler checks CMake runs while configuring
# (CMAKE_TRY_COMPILE_PLATFORM_VARIABLES).
include_guard(GLOBAL)

get_filename_component(TC32_COMMON_DIR "${CMAKE_CURRENT_LIST_DIR}/.." ABSOLUTE)

set(_tc32_settings TC32_TOOLCHAIN_DIR TC32_RUNTIME_DIR TC32_GCC_VERSION PYTHON_EXECUTABLE)

# Settings from the environment file, unless every one is already known.
set(_tc32_missing FALSE)
foreach(_name IN LISTS _tc32_settings)
  if(NOT DEFINED ${_name} AND NOT DEFINED ENV{${_name}})
    set(_tc32_missing TRUE)
  endif()
endforeach()
if(_tc32_missing)
  if(NOT DEFINED TC32_ENVIRONMENT_FILE)
    if(DEFINED ENV{TC32_ENVIRONMENT_FILE})
      set(TC32_ENVIRONMENT_FILE "$ENV{TC32_ENVIRONMENT_FILE}")
    else()
      set(TC32_ENVIRONMENT_FILE "${CMAKE_SOURCE_DIR}/environment.txt")
    endif()
  endif()
  if(EXISTS "${TC32_ENVIRONMENT_FILE}")
    file(STRINGS "${TC32_ENVIRONMENT_FILE}" _tc32_lines)
    foreach(_line IN LISTS _tc32_lines)
      if(_line MATCHES "^[ \t]*#" OR _line MATCHES "^[ \t]*$")
        continue()
      endif()
      if(NOT _line MATCHES "^[ \t]*([A-Za-z_][A-Za-z0-9_]*)[ \t]*=[ \t]*(.*[^ \t])[ \t]*$")
        message(FATAL_ERROR "${TC32_ENVIRONMENT_FILE}: not NAME=VALUE: ${_line}")
      endif()
      set(_tc32_file_${CMAKE_MATCH_1} "${CMAKE_MATCH_2}")
    endforeach()
  endif()
endif()

foreach(_name IN LISTS _tc32_settings)
  if(DEFINED ${_name})
    set(_value "${${_name}}")
  elseif(DEFINED ENV{${_name}})
    file(TO_CMAKE_PATH "$ENV{${_name}}" _value)
  elseif(DEFINED _tc32_file_${_name})
    set(_value "${_tc32_file_${_name}}")
  elseif(_name STREQUAL "PYTHON_EXECUTABLE")
    # Not given: any Python 3 on PATH.
    find_program(_tc32_python NAMES python3 python REQUIRED)
    set(_value "${_tc32_python}")
  else()
    message(FATAL_ERROR "${_name} is not set. Give it with -D${_name}=..., as an "
                        "environment variable, or in environment.txt "
                        "(see ${TC32_COMMON_DIR}/environment.example.txt).")
  endif()
  set(${_name} "${_value}")
endforeach()

list(APPEND CMAKE_TRY_COMPILE_PLATFORM_VARIABLES ${_tc32_settings})
