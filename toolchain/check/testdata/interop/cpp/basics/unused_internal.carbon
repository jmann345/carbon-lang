// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
// EXTRA-ARGS: --clang-arg=-Wunused
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/basics/unused_internal.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/basics/unused_internal.carbon

// --- unused.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
static int n = 0;
// CHECK:STDERR:        ╭─┤ unused.carbon:[[@LINE+6]]:13
// CHECK:STDERR: ->     │ static void f() {}
// CHECK:STDERR:        ·             ┳
// CHECK:STDERR:        ·             ┗━━┫ warning: unused function 'f' [CppInteropParseWarning]
// CHECK:STDERR:        ╰────
// CHECK:STDERR:
static void f() {}
// Clang warns about an unused `inline` function only in its main file, and
// code in `inline Cpp` is not in it.
static inline void g() {}
''';

// --- not_unused.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
static int n = 0;
static void f() {}
''';

fn F() -> i32 {
  Cpp.f();
  return Cpp.n;
}

// --- include_level.carbon

library "[[@TEST_NAME]]";

import Cpp;

// Code in `inline Cpp` is included from its Carbon file, which is included from
// Clang's main file, so it is two include levels down.
inline Cpp '''
static_assert(__INCLUDE_LEVEL__ == 2);
''';
