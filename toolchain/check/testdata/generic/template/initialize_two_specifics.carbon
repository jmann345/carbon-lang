// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/generic/template/initialize_two_specifics.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/generic/template/initialize_two_specifics.carbon

// --- two_specifics.carbon
library "[[@TEST_NAME]]";

fn Pair[template T: type](x: T) -> (T, T) {
  return (x, x);
}

//@dump-sem-ir-begin
fn Mix[template T: type](x: T) -> ((T, T), i32, (T, T)) {
  return (Pair(x), 0, Pair(x));
}
//@dump-sem-ir-end

alias S = {.a: i32, .b: i32};

//@dump-sem-ir-begin
fn UseInt() -> ((i32, i32), i32, (i32, i32)) {
  return Mix(1 as i32);
}

fn UseStruct(s: S) -> ((S, S), i32, (S, S)) {
  return Mix(s);
}
//@dump-sem-ir-end

// --- fail_convert_in_one_specific.carbon
library "[[@TEST_NAME]]";

fn Pair[template T: type](x: T) -> (T, T) {
  return (x, x);
}

fn Narrow[template T: type](x: T) -> ((i32, i32), (i32, i32)) {
  return (Pair(x), Pair(x));
}

fn UseInt() -> ((i32, i32), (i32, i32)) {
  return Narrow(1 as i32);
}

fn UseBool() -> ((i32, i32), (i32, i32)) {
  return Narrow(true);
}
