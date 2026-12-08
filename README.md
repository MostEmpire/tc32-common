# tc32-common — base headers and build kit for Telink TC32 projects

This repository contains code and environment configuration common for multiple
libraries and the app code, so if you want To build a standalone library or the.
whole application, include this repo in the build process as well.
It is used in `libzb`, `libdrv`, `libsoftfp` open-source variants reconstructed
by me. Each of them includes this repository as a git submodule.

```
include/       base headers shared by the firmware, libzb and libdrv
cmake/         CMake toolchain file, shared settings, default compiler options
tools/         Python helpers: tool launcher, settings, the Python build
environment.example.txt   template for the machine-specific settings
```

## Headers

- `include/fw.h` — the Telink SDK's base integer types (`u8` … `s32`),
  `bool` with `TRUE`/`FALSE`, the status types `status_t` and `nv_sts_t`
  with `SUCCESS`, `startup_state_e`, declarations of a few functions in the
  SDK's flash driver, watchdog and startup code, and the `RAM_CODE(f)` and
  `likely()`/`unlikely()` helpers.
- `include/sdk_list.h` — the SDK's singly linked list (`list_t`,
  `listHead`, `listAdd`, `listRemove`, `listLength`), defined in the SDK's
  `proj/common/list.c`.

`fw.h`'s `bool` is the SDK's `u8` typedef, not C99 `_Bool`, and `nv_sts_t`
is a byte rather than the SDK's enum; the header explains both.

## Build kit

- `cmake/tc32-toolchain.cmake` — the toolchain file. A project selects it
  itself, before `project()`.
- `cmake/environment.cmake` — the machine-specific settings
  (`TC32_TOOLCHAIN_DIR`, `TC32_RUNTIME_DIR`, `TC32_GCC_VERSION`,
  `PYTHON_EXECUTABLE`), from `-D`, the environment, or `environment.txt` in
  the top-level project; see `environment.example.txt`.
- `cmake/tc32-common.cmake` — included after `project()`: checks the
  compiler version, reads the compiler options, routes every tool call
  through `tools/tc32env.py`, and defines `tc32_library()`.
- `cmake/compile_flags.txt` — the default compiler options, one per line.
  A parent project may use its own file (`TC32_COMPILE_FLAGS_FILE`).
- `tools/fwenv.py`, `tools/tc32build.py` — the same for the Python build;
  each library's `build.py` uses them.
- `tools/tc32env.py` — runs a TC32 tool with its MSYS runtime DLLs on
  `PATH`; the TC32 binaries do not start without them.

## Prerequisites

- Telink TC32 toolchain, GCC 4.5.1-tc32 (part of Telink's IDE for the TLSR8
  series).
- Python 3.8 or newer.
- For CMake builds: CMake 3.20 or newer and Ninja (or Make).

## Licence

Apache License 2.0; see `LICENSE`. The headers restate declarations of the
Telink Zigbee SDK: Copyright (c) 2021 Telink Semiconductor (Shanghai) Co.,
Ltd., Copyright (C) 2026 The tc32-common authors.
