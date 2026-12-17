// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/check/testdata/union/redecl_import.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/check/testdata/union/redecl_import.carbon

// A union may be forward-declared like a class (docs/design/unions.md,
// "Declaring a union"). A redeclaration keeps the introducer of the first
// declaration, also across the import of the API file into its implementation
// file: changing between `class` and `union` is a duplicate name, and a
// redundant redeclaration of a union is named as a `union`.

// --- decl_in_api.carbon
library "[[@TEST_NAME]]";

union U;
class C;

// --- decl_in_api.impl.carbon
impl library "[[@TEST_NAME]]";

//@dump-sem-ir-begin
union U {
  var a: i32;
  var b: i32;
}

class C {
  var c: i32;
}

fn F() -> i32 {
  var u: U = {.a = 1};
  return u.a;
}
//@dump-sem-ir-end

// --- kind_mismatch.carbon
library "[[@TEST_NAME]]";

union U2;
class C2;

// --- fail_kind_mismatch.impl.carbon
impl library "[[@TEST_NAME]]";

class U2 {
  var a: i32;
}

union C2 {
  var b: i32;
}

// --- fail_union_then_class.carbon
library "[[@TEST_NAME]]";

union V;

class V {
  var a: i32;
}

// --- fail_redundant.carbon
library "[[@TEST_NAME]]";

union W;
union W;

// --- def_in_api.carbon
library "[[@TEST_NAME]]";

union X {
  var a: i32;
}

// --- fail_def_in_api.impl.carbon
impl library "[[@TEST_NAME]]";

union X;
