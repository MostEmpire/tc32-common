# CMake toolchain file for the Telink TC32 cross compiler (tc32-elf-gcc).
# Projects built on tc32-common select it themselves, before project();
# there is no need to pass -DCMAKE_TOOLCHAIN_FILE.
include("${CMAKE_CURRENT_LIST_DIR}/environment.cmake")

set(CMAKE_SYSTEM_NAME Generic)
set(CMAKE_SYSTEM_PROCESSOR tc32)

set(_tc32 "${TC32_TOOLCHAIN_DIR}/tc32-elf-")
set(_exe "")
if(EXISTS "${_tc32}gcc.exe")
  set(_exe ".exe")
endif()
set(CMAKE_C_COMPILER   "${_tc32}gcc${_exe}")
set(CMAKE_ASM_COMPILER "${_tc32}gcc${_exe}")
set(CMAKE_AR           "${_tc32}ar${_exe}" CACHE FILEPATH "" FORCE)
set(CMAKE_RANLIB       "${_tc32}ranlib${_exe}" CACHE FILEPATH "" FORCE)
set(CMAKE_LINKER       "${_tc32}ld${_exe}" CACHE FILEPATH "" FORCE)
set(CMAKE_OBJCOPY      "${_tc32}objcopy${_exe}" CACHE FILEPATH "" FORCE)
set(CMAKE_NM           "${_tc32}nm${_exe}" CACHE FILEPATH "" FORCE)

# Bare metal: there is no C library to link a test program against.
set(CMAKE_TRY_COMPILE_TARGET_TYPE STATIC_LIBRARY)

# The TC32 binaries are MSYS programs. This PATH reaches the compiler checks
# CMake runs while configuring; at build time cmake/tc32-common.cmake routes
# every call through tools/tc32env.py instead.
set(ENV{PATH} "${TC32_RUNTIME_DIR};$ENV{PATH}")
