// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/interop/cpp/operators/export_comparison_default_member.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/interop/cpp/operators/export_comparison_default_member.carbon

// --- fail_todo_default_not_equal.carbon
// A member that an impl takes from the interface's `default fn` is not exported,
// so C++17 has no `operator!=`. C++20 rewrites `x != y` as `!(x == y)`.
library "[[@TEST_NAME]]";

import Cpp;

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.EqWith(Meters) {
  fn Equal(self, other: Meters) -> bool { return self.value == other.value; }
}

inline Cpp '''
inline int CompareInCpp(int a, int b) {
  Carbon::Meters x = Carbon::Meters::Make(a);
  Carbon::Meters y = Carbon::Meters::Make(b);
  // CHECK:STDERR:        ╭─┤ fail_todo_default_not_equal.carbon:[[@LINE+10]]:28
  // CHECK:STDERR: ->     │   return (x == y) + 2 * (x != y);
  // CHECK:STDERR:        ·                          ─ ┳  ─
  // CHECK:STDERR:        ·                            ┗━━┫ error: invalid operands to binary expression
  // CHECK:STDERR:        ·                               ┃        ('Carbon::Meters' (aka
  // CHECK:STDERR:        ·                               ┃        'Carbon::Main::Meters') and
  // CHECK:STDERR:        ·                               ┃        'Carbon::Meters')
  // CHECK:STDERR:        ·                               ┃        [CppInteropParseError]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  return (x == y) + 2 * (x != y);
}
''';

fn Run() -> i32 { return Cpp.CompareInCpp(1, 2); }
