# CMake language support for Carbon

<!--
Part of the Carbon Language project, under the Apache License v2.0 with LLVM
Exceptions. See /LICENSE for license information.
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
-->

This directory makes `.carbon` sources a first-class CMake language, built with
an installed Carbon toolchain (the nightly tarball). It holds the four modules
CMake looks up for a language it does not know itself, plus one helper file:

| File                                   | Role                                                                                                                                                                                               |
| -------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `CMakeDetermineCarbonCompiler.cmake`   | Finds `carbon` (the `CMAKE_Carbon_COMPILER` cache entry, the `CARBON` environment variable, then `PATH`), identifies it from `carbon version`, and reads the install layout from `carbon config --json`. |
| `CMakeCarbonCompiler.cmake.in`         | The per-build compiler file CMake writes into `CMakeFiles/<version>/`.                                                                                                                             |
| `CMakeCarbonInformation.cmake`         | The compile, link and archive rules, the include and define flags, and the per-configuration flag defaults.                                                                                       |
| `CMakeTestCarbonCompiler.cmake`        | The `try_compile` of a one-line program that proves the compiler works.                                                                                                                            |
| `CarbonConfig.cmake`                   | Package configuration file installed at `lib/carbon/cmake/CarbonConfig.cmake` for `find_package(Carbon CONFIG)`: adds the module directory to `CMAKE_MODULE_PATH`, seeds compiler paths, and includes `CarbonTargets.cmake`. |
| `CarbonTargets.cmake`                  | `carbon_add_library`, `carbon_add_executable` and `carbon_add_core_library`: whole-package compilation on top of CMake's one-object-per-source rule, and the Core `io` library as a target.       |

## Using it

With an installed Carbon toolchain, use `find_package(Carbon CONFIG REQUIRED)`
before `project()` (pointing CMake at the unpacked toolchain prefix by way of
`-DCMAKE_PREFIX_PATH=<toolchain>`, `-DCarbon_ROOT=<toolchain>`, or
`<toolchain>/bin` on `PATH`):

```cmake
cmake_minimum_required(VERSION 3.28)
find_package(Carbon CONFIG REQUIRED)
project(my_project LANGUAGES Carbon)

carbon_add_core_library(io)
add_executable(hello hello.carbon)
target_link_libraries(hello PRIVATE Carbon::core_io)
```

You can also call `find_package(Carbon CONFIG REQUIRED)` after
`project(my_project LANGUAGES NONE)` and then call `enable_language(Carbon)`.
User-set `CMAKE_Carbon_COMPILER` and `CMAKE_CXX_COMPILER` cache entries always
override the defaults seeded by `CarbonConfig.cmake`.

The user guide is [Build systems: CMake and Make](/docs/guides/build_systems.md)
and the worked example is [examples/cmake](/examples/cmake/README.md), which
builds a single-file program, a two-file package behind a static library, and a
Carbon program calling C++ under the Unix Makefiles generator, the Ninja
generator and a plain Makefile.

## Installation

The modules in this directory (including `CarbonConfig.cmake`) are packaged into
`lib/carbon/cmake/` of the installed toolchain tree alongside the Bazel files in
`lib/carbon/bazel/`. CMake's config-mode package search locates
`<prefix>/lib/carbon/cmake/CarbonConfig.cmake` automatically when `<prefix>` is
supplied through `CMAKE_PREFIX_PATH`, `Carbon_ROOT`, or `PATH`.
