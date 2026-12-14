// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/primitives.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/builtins/primitive_assign.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/builtins/primitive_assign.carbon

// --- call.carbon

library "[[@TEST_NAME]]";

fn AssignInt(ref a: i32, b: i32) = "primitive_assign";
fn AssignBool(ref a: bool, b: bool) = "primitive_assign";
fn AssignPointer(ref a: i32*, b: i32*) = "primitive_assign";

fn Call(ref n: i32, m: i32, ref b: bool, c: bool, ref p: i32*, q: i32*) {
  //@dump-sem-ir-begin
  AssignInt(ref n, m);
  AssignBool(ref b, c);
  AssignPointer(ref p, q);
  //@dump-sem-ir-end
}

// --- fail_not_ref.carbon

library "[[@TEST_NAME]]";

fn NotRef(a: i32, b: i32) = "primitive_assign";

// --- fail_mixed_types.carbon

library "[[@TEST_NAME]]";

fn MixedTypes(ref a: i32, b: i64) = "primitive_assign";

// --- fail_return_type.carbon

library "[[@TEST_NAME]]";

fn ReturnType(ref a: i32, b: i32) -> i32 = "primitive_assign";

// --- fail_class_with_fields.carbon

library "[[@TEST_NAME]]";

// A class does not support a primitive copy: its values are passed by address.
class C {
  var x: i32;
  var y: i32;
}

fn AssignClass(ref a: C, b: C) = "primitive_assign";

// --- fail_one_param.carbon

library "[[@TEST_NAME]]";

fn OneParam(ref a: i32) = "primitive_assign";

// --- fail_three_params.carbon

library "[[@TEST_NAME]]";

fn ThreeParams(ref a: i32, b: i32, c: i32) = "primitive_assign";
