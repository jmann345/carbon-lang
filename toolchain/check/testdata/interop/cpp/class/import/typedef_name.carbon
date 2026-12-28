// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/class/import/typedef_name.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/class/import/typedef_name.carbon

// --- fail_convert_typedef_names.carbon
library "[[@TEST_NAME]]";
import Cpp inline '''
typedef struct { int n; } First, AlsoFirst;
using Second = struct { int n; };
typedef enum { Red } Color;
struct Outer { typedef struct { int n; } Inner; };
''';

// A class without a name of its own has the first typedef name of its declaration.
fn SecondToFirst(p: Cpp.Second*) -> Cpp.AlsoFirst* {
  // CHECK:STDERR:        ╭─┤ fail_convert_typedef_names.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   return p;
  // CHECK:STDERR:        ·   ┳━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot implicitly convert expression of type `Cpp.Second*` to
  // CHECK:STDERR:        ·      ┃        `Cpp.First*`
  // CHECK:STDERR:        ·      ┃        [ConversionFailure]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return p;
}
fn ColorToInner(p: Cpp.Color*) -> Cpp.Outer.Inner* {
  // CHECK:STDERR:        ╭─┤ fail_convert_typedef_names.carbon:[[@LINE+8]]:3
  // CHECK:STDERR: ->     │   return p;
  // CHECK:STDERR:        ·   ┳━━━━━━━━
  // CHECK:STDERR:        ·   ┗━━┫ error: cannot implicitly convert expression of type `Cpp.Color*` to
  // CHECK:STDERR:        ·      ┃        `Cpp.Inner*`
  // CHECK:STDERR:        ·      ┃        [ConversionFailure]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return p;
}
