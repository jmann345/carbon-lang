// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --target=x86_64-linux-gnu
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/template/var_param_storage.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/template/var_param_storage.carbon

// An initialization in a template that builds a call with a by-value
// parameter lowers to the same calls as the concrete initialization.

// --- by_value_ctor.carbon
library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct A { A(const A&); ~A(); static auto Make() -> A; };
struct B { B(A); ~B(); };
''';

fn UseConcrete() {
  var b: Cpp.B = Cpp.A.Make();
}

fn F(template T: type) {
  var b: T = Cpp.A.Make();
}

fn UseTemplate() {
  F(Cpp.B);
}

// --- var_self_conversion.carbon
library "[[@TEST_NAME]]";

class Other { var n: i32; }

class Part {
  var n: i32;
  fn Make() -> Self { return {.n = 1}; }
  impl as Core.Copy {
    fn Op(self: Self) -> Self { return {.n = self.n + 10}; }
  }
  impl as Core.ImplicitAs(Other) {
    fn Convert(var self: Self) -> Other { return {.n = self.n}; }
  }
}

fn UseConcrete() -> i32 {
  var o: Other = Part.Make();
  return o.n;
}

fn F(template T: type) -> i32 {
  var o: T = Part.Make();
  return o.n;
}

fn UseTemplate() -> i32 {
  return F(Other);
}

// --- dependent_var_param_call.carbon
library "[[@TEST_NAME]]";

class Part {
  var n: i32;
  fn Make() -> Self { return {.n = 1}; }
  impl as Core.Copy {
    fn Op(self: Self) -> Self { return {.n = self.n + 10}; }
  }
}

class Other {
  var n: i32;
  fn From(var p: Part) -> Self { return {.n = p.n}; }
}

fn UseConcrete() -> i32 {
  var o: Other = Other.From(Part.Make());
  return o.n;
}

fn F(template T: type) -> i32 {
  var o: T = T.From(Part.Make());
  return o.n;
}

fn UseTemplate() -> i32 {
  return F(Other);
}
