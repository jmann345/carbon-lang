// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/eval/result_type_in_generic_call.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/eval/result_type_in_generic_call.carbon

// --- class_result.carbon
library "[[@TEST_NAME]]";

class Size {
  var n: i32;
  eval fn Make(n: i32) -> Self { return {.n = n}; }
}

class Sized(S: Size) {
  fn Get(unused self) -> i32 { return S.n; }
}

class Factory(N: i32) {
  fn Make() -> Sized(Size.Make(N)) { return {}; }
}

// The result type of `Make` has an argument made by an `eval fn` in the
// declaration of `Make`. When `GetSize` is checked for a specific, that
// argument is computed again there.
fn GetSize[N: i32](unused factory: Factory(N)) -> i32 {
  return Factory(N).Make().Get();
}

fn Run() -> i32 { return GetSize({} as Factory(3)); }

// --- tuple_result.carbon
library "[[@TEST_NAME]]";

eval fn Pair(n: i32) -> (i32, i32) { return (n, n); }

class Sized(S: (i32, i32)) {
  fn Get(unused self) -> i32 { return S.0; }
}

class Factory(N: i32) {
  fn Make() -> Sized(Pair(N)) { return {}; }
}

fn GetSize[N: i32](unused factory: Factory(N)) -> i32 {
  return Factory(N).Make().Get();
}

fn Run() -> i32 { return GetSize({} as Factory(3)); }
