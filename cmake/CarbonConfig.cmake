# Part of the Carbon Language project, under the Apache License v2.0 with LLVM
# Exceptions. See /LICENSE for license information.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

# CMake package configuration file for an installed Carbon toolchain.
#
# Located by `find_package(Carbon CONFIG)` under `<prefix>/lib/carbon/cmake/`
# (or `<install_root>/cmake/` in a Bazel install tree) via `CMAKE_PREFIX_PATH`,
# `Carbon_ROOT`, `Carbon_DIR`, or `<prefix>/bin` on `PATH`.
#
# Typical usage before `project()`:
#   find_package(Carbon CONFIG REQUIRED)
#   project(my_project LANGUAGES Carbon CXX)
#
# Or after `project(... LANGUAGES NONE)`:
#   project(my_project LANGUAGES NONE)
#   find_package(Carbon CONFIG REQUIRED)
#   enable_language(Carbon)
#
# Outputs:
#   Carbon_FOUND           - Always TRUE when this file is loaded.
#   Carbon_CMAKE_DIR       - Directory containing Carbon's CMake modules.
#   Carbon_INSTALL_ROOT    - Toolchain install root (parent of `core/` and
#                            `llvm/bin/`), when present adjacent to this file.
#   Carbon_COMPILER        - Path to the `carbon` driver (`bin/carbon` or
#                            `carbon-busybox`), if present in the install.
#   Carbon_CLANG_COMPILER  - Path to the toolchain's `clang`, if present.
#   Carbon_CXX_COMPILER    - Path to the toolchain's `clang++`, if present.
#   Carbon_LLVM_BINDIR     - Path to the toolchain's `llvm/bin`, if present.
#
# Side effects:
#   - Appends `Carbon_CMAKE_DIR` to `CMAKE_MODULE_PATH` (if not already listed)
#     so `project(... LANGUAGES Carbon)` and `enable_language(Carbon)` locate
#     Carbon's language modules.
#   - Seeds `CMAKE_Carbon_COMPILER` and `CMAKE_CXX_COMPILER` from the located
#     installation if they are not already set (user-specified compilers always
#     win).
#   - Includes `CarbonTargets.cmake` so `carbon_add_library`,
#     `carbon_add_executable`, and `carbon_add_core_library` are available.

get_filename_component(Carbon_CMAKE_DIR "${CMAKE_CURRENT_LIST_DIR}" ABSOLUTE)
get_filename_component(_carbon_candidate_root "${Carbon_CMAKE_DIR}/.." ABSOLUTE)

if(EXISTS "${_carbon_candidate_root}/carbon_install.txt")
  set(Carbon_INSTALL_ROOT "${_carbon_candidate_root}")

  # Prefer `<prefix>/bin/carbon` in an FHS/tarball layout (`<prefix>/lib/carbon`),
  # falling back to `<install_root>/carbon-busybox` (e.g. a Bazel install tree).
  get_filename_component(_carbon_prefix "${Carbon_INSTALL_ROOT}/../.." ABSOLUTE)
  if(EXISTS "${_carbon_prefix}/bin/carbon")
    set(Carbon_COMPILER "${_carbon_prefix}/bin/carbon")
  elseif(EXISTS "${Carbon_INSTALL_ROOT}/carbon-busybox")
    set(Carbon_COMPILER "${Carbon_INSTALL_ROOT}/carbon-busybox")
  endif()
  unset(_carbon_prefix)

  if(IS_DIRECTORY "${Carbon_INSTALL_ROOT}/llvm/bin")
    set(Carbon_LLVM_BINDIR "${Carbon_INSTALL_ROOT}/llvm/bin")
    if(EXISTS "${Carbon_LLVM_BINDIR}/clang")
      set(Carbon_CLANG_COMPILER "${Carbon_LLVM_BINDIR}/clang")
    endif()
    if(EXISTS "${Carbon_LLVM_BINDIR}/clang++")
      set(Carbon_CXX_COMPILER "${Carbon_LLVM_BINDIR}/clang++")
    endif()
  endif()

  if(NOT CMAKE_Carbon_COMPILER AND Carbon_COMPILER)
    set(CMAKE_Carbon_COMPILER "${Carbon_COMPILER}")
  endif()
  if(NOT CMAKE_CXX_COMPILER AND Carbon_CXX_COMPILER)
    set(CMAKE_CXX_COMPILER "${Carbon_CXX_COMPILER}")
  endif()
endif()
unset(_carbon_candidate_root)

if(NOT "${Carbon_CMAKE_DIR}" IN_LIST CMAKE_MODULE_PATH)
  list(APPEND CMAKE_MODULE_PATH "${Carbon_CMAKE_DIR}")
endif()

include("${Carbon_CMAKE_DIR}/CarbonTargets.cmake")

set(Carbon_FOUND TRUE)
