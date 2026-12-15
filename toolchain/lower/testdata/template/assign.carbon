// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/template/assign.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/template/assign.carbon

// --- non_dependent_initializer_two_specifics.carbon
library "[[@TEST_NAME]]";

class Copyable {
  var n: i32;
  fn Make() -> Self { return {.n = 7}; }
  impl as Core.Copy {
    fn Op(self) -> Self { return {.n = self.n}; }
  }
}

class HolderA { var c: Copyable; var pad: i32; }
class HolderB { var pad: i32; var c: Copyable; }

fn SetC[template T: type](ref t: T) {
  t.c = Copyable.Make();
}

fn Use(ref a: HolderA, ref b: HolderB) {
  SetC(ref a);
  SetC(ref b);
}

// --- member_of_class_template.carbon
library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct C {
  C(const C&);
  C(C&&);
  auto operator=(const C&) -> C&;
  auto operator=(C&&) -> C&;
  ~C();
  static auto Make() -> C;
};
''';

class Copyable {
  var n: i32;
  fn Make() -> Self { return {.n = 1}; }
  impl as Core.Copy {
    fn Op(self) -> Self { return {.n = self.n}; }
  }
}

class Box(template T: type) {
  var x: T;
  fn SetFrom(ref self, v: T) { self.x = v; }
  fn SetMade(ref self) { self.x = T.Make(); }
}

fn UseTemplate(ref bc: Box(Cpp.C), c: Cpp.C,
               ref bk: Box(Copyable), k: Copyable) {
  bc.SetFrom(c);
  bc.SetMade();
  bk.SetFrom(k);
  bk.SetMade();
}

fn UseConcrete(ref bc: Box(Cpp.C), c: Cpp.C,
               ref bk: Box(Copyable), k: Copyable) {
  bc.x = c;
  bc.x = Cpp.C.Make();
  bk.x = k;
  bk.x = Copyable.Make();
}

// --- nested_template.carbon
library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct C {
  C(const C&);
  auto operator=(const C&) -> C&;
  ~C();
};
''';

fn Inner[template U: type](ref d: U, s: U) { d = s; }

fn Outer[template T: type](ref d: T, s: T) { Inner(ref d, s); }

fn Use(ref a: Cpp.C, b: Cpp.C) { Outer(ref a, b); }
