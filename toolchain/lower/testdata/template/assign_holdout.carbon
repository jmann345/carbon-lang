// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/template/assign_holdout.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/template/assign_holdout.carbon

// --- move_only_by_value_operator.carbon
library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct M {
  M(M&&);
  M(const M&) = delete;
  auto operator=(M) -> M&;
  ~M();
  static auto Make() -> M;
};
''';

class Holder {
  var pad: i32;
  var m: Cpp.M;
}

fn SetM[template T: type](ref t: T) {
  t.m = Cpp.M.Make();
}

fn UseTemplate(ref h: Holder) {
  SetM(ref h);
}

fn UseConcrete(ref h: Holder) {
  h.m = Cpp.M.Make();
}

// --- nested_initializer_to_impl.carbon
library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct C {
  C(const C&);
  ~C();
  static auto Make() -> C;
};
''';

class W {
  var n: i32;
  impl as Core.AssignWith((Cpp.C, i32)) {
    fn Op(ref self, other: (Cpp.C, i32)) { self.n = other.1; }
  }
}

class Holder {
  var pad: i32;
  var w: W;
}

fn SetW[template T: type](ref t: T) {
  t.w = (Cpp.C.Make(), 5 as i32);
}

fn UseTemplate(ref h: Holder) {
  SetW(ref h);
}

fn UseConcrete(ref h: Holder) {
  h.w = (Cpp.C.Make(), 5 as i32);
}

// --- non_dependent_struct_literal_two_specifics.carbon
library "[[@TEST_NAME]]";

class Part {
  var n: i32;
  fn Make(n: i32) -> Self { return {.n = n}; }
  impl as Core.Copy {
    fn Op(self) -> Self { return {.n = self.n}; }
  }
}

class HolderA { var p: {.a: Part, .b: Part}; var pad: i32; }
class HolderB { var pad: i32; var p: {.a: Part, .b: Part}; }

fn SetP[template T: type](ref t: T) {
  t.p = {.a = Part.Make(1), .b = Part.Make(2)};
}

fn Use(ref a: HolderA, ref b: HolderB) {
  SetP(ref a);
  SetP(ref b);
}
