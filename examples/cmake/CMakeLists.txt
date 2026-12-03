# Part of the Carbon Language project, under the Apache License v2.0 with LLVM
# Exceptions. See /LICENSE for license information.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

# An example project built with the Carbon toolchain through the CMake package
# installed at lib/carbon/cmake/CarbonConfig.cmake (see
# /docs/guides/build_systems.md). It builds three programs: `hello` (one Carbon
# file), `widget_main` (a two-file Carbon package consumed through a static
# library) and `mixed` (Carbon calling C++ compiled by the toolchain's own
# drop-in clang++).
cmake_minimum_required(VERSION 3.28)

# Locate the installed Carbon toolchain via `find_package(Carbon CONFIG)`.
# Users can point CMake at an unpacked toolchain directory with standard
# `-DCMAKE_PREFIX_PATH=<dir>` or `-DCarbon_ROOT=<dir>`, with
# `-DCARBON_TOOLCHAIN=<dir>` (or the `CARBON_TOOLCHAIN` environment variable),
# or by putting `<dir>/bin` on `PATH`. This runs BEFORE `project()` so
# `CarbonConfig.cmake` adds `lib/carbon/cmake/` to `CMAKE_MODULE_PATH` and
# seeds `CMAKE_Carbon_COMPILER` / `CMAKE_CXX_COMPILER` (user-set compilers
# always win).
if(NOT CARBON_TOOLCHAIN AND NOT "$ENV{CARBON_TOOLCHAIN}" STREQUAL "")
  set(CARBON_TOOLCHAIN "$ENV{CARBON_TOOLCHAIN}" CACHE PATH
    "Carbon toolchain directory (the parent of bin/carbon)")
endif()

# Compilers are fixed at the first configure: refuse a mismatched
# `CARBON_TOOLCHAIN` rather than silently building with the old one.
if(DEFINED _CARBON_TOOLCHAIN_CONFIGURED
    AND NOT _CARBON_TOOLCHAIN_CONFIGURED STREQUAL CARBON_TOOLCHAIN)
  message(FATAL_ERROR
    "CARBON_TOOLCHAIN changed from '${_CARBON_TOOLCHAIN_CONFIGURED}' to "
    "'${CARBON_TOOLCHAIN}'; the compilers are fixed at the first configure. "
    "Use a fresh build directory (cmake --fresh ...).")
endif()
set(_CARBON_TOOLCHAIN_CONFIGURED "${CARBON_TOOLCHAIN}" CACHE INTERNAL
  "The CARBON_TOOLCHAIN this build directory was configured with")

if(CARBON_TOOLCHAIN)
  find_package(Carbon CONFIG REQUIRED
    PATHS "${CARBON_TOOLCHAIN}"
    NO_DEFAULT_PATH)
else()
  find_package(Carbon CONFIG REQUIRED)
endif()

project(carbon_cmake_example LANGUAGES Carbon CXX)

# Core's `io` library: programs calling Core.PrintStr link this archive
# explicitly when `carbon link` does not supply Core library impl objects.
carbon_add_core_library(io)

# One Carbon file: plain add_executable works.
add_executable(hello hello/hello.carbon)
target_link_libraries(hello PRIVATE Carbon::core_io)

# A two-file package (API + impl) as a static library, consumed by another
# package: the helpers put the whole package on every compile line.
carbon_add_library(widget STATIC
  SOURCES widget/widget.carbon widget/widget.impl.carbon)
carbon_add_executable(widget_main SOURCES widget/main.carbon DEPS widget)
target_link_libraries(widget_main PRIVATE Carbon::core_io)

# Carbon importing a C++ header: the C++ half is an ordinary CXX library
# compiled by the toolchain's clang++; its PUBLIC include directory reaches
# the Carbon compile line as `--clang-arg=-I`. The header dependency is
# explicit (OBJECT_DEPENDS): `carbon compile` writes no depfile.
add_library(twice STATIC mixed/twice.cpp)
target_include_directories(twice PUBLIC mixed)
add_executable(mixed mixed/main.carbon)
set_source_files_properties(mixed/main.carbon PROPERTIES
  OBJECT_DEPENDS "${CMAKE_CURRENT_SOURCE_DIR}/mixed/twice.h")
target_link_libraries(mixed PRIVATE twice)
