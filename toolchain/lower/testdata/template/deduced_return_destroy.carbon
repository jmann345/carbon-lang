// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/template/deduced_return_destroy.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/template/deduced_return_destroy.carbon

// --- return_then_returned_var.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct C {
  C(const C&);
  ~C();
  auto Get() const -> int;
  static auto Make() -> C;
};
''';

// The return type is deduced at the `returned var`, which converts the earlier
// `return`. In the specific, the `return`'s temporary is destroyed once,
// before it returns.
fn Template[template T: type](unused ref a: T) -> auto {
  return T.Make().Get();
  returned var r: i32 = 0;
  return var;
}

fn Use(ref c: Cpp.C) -> i32 {
  return Template(ref c);
}
