// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/operators/export_unary.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/operators/export_unary.carbon

// --- negate_and_inc.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.Negate where .Result = Meters {
  fn Op(self) -> Meters { return {.value = -self.value}; }
}

impl Meters as Core.Inc { fn Op(ref self) { ++self.value; } }

inline Cpp '''
inline int UpdateInCpp(int a) {
  Carbon::Meters m = Carbon::Meters::Make(a);
  ++m;
  return (-m).value;
}
''';

fn Run() -> i32 { return Cpp.UpdateInCpp(1); }
