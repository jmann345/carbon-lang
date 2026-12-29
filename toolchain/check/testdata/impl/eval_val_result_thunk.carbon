// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/impl/eval_val_result_thunk.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/impl/eval_val_result_thunk.carbon

// --- eval_val_result_is_constant.carbon

library "[[@TEST_NAME]]";

// A direct call that can run during compilation keeps the callee's type, so its
// result is still a constant: the conversion to `i64` may only run at runtime.
interface Get {
  eval fn GetLong() -> val i64;
}
class Source {}
impl Source as Get {
  eval fn GetLong() -> i32 { return 3; }
}

fn F() {
  var unused a: array(i32, Source.(Get.GetLong)());
}
