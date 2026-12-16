// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --target=x86_64-linux-gnu
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/template/var_param_storage_dependent_holdout_lowering.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/template/var_param_storage_dependent_holdout_lowering.carbon

// The first two splits of var_param_storage_dependent_holdout.carbon, apart
// from its third, which is rejected, so that their lowering is checked. Each
// template should make the same calls as its concrete twin. The template does
// not yet destroy the temporaries and parameters that the concrete one
// destroys: delayed actions have no cleanup scope of their own yet.

// --- nested_template_by_value_ctor.carbon
library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct A {
  A(A&&);
  A(const A&) = delete;
  ~A();
  static auto Make() -> A;
};
struct B { B(A); ~B(); };
''';

fn UseConcrete() {
  var unused b: Cpp.B = Cpp.A.Make();
}

fn F(template T: type) {
  var unused b: Cpp.B = T.Make();
}

fn G(template U: type) {
  F(U);
}

fn UseTemplate() {
  G(Cpp.A);
}

// --- two_specifics_var_self_conversion.carbon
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

class Part2 {
  var n: i32;
  fn Make() -> Self { return {.n = 2}; }
  impl as Core.Copy {
    fn Op(self: Self) -> Self { return {.n = self.n + 100}; }
  }
  impl as Core.ImplicitAs(Other) {
    fn Convert(var self: Self) -> Other { return {.n = self.n}; }
  }
}

fn UseConcrete() -> i32 {
  var o: Other = Part.Make();
  var o2: Other = Part2.Make();
  return o.n + o2.n;
}

fn F(template T: type) -> i32 {
  var o: Other = T.Make();
  return o.n;
}

fn UseTemplate() -> i32 {
  return F(Part) + F(Part2);
}
