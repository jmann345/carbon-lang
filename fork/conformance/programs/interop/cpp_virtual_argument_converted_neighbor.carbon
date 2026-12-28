// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   127
//   127
//   9
//   9
//   137
//   137
//   9
//   9
//
// The conversion uses both fields of a register-sized class. C replaces
// the following scalar method. D changes only F. Each group compares
// Carbon and C++ calls to F, then Carbon and C++ calls to Tag.

import Core library "io";
import Cpp inline '''c++
struct Root { virtual ~Root() {} };
''';

class Arg { var value: i32; var extra: i64; }

impl Arg as Core.ImplicitAs(i32) {
  fn Convert(self) -> i32 { return self.value + (self.extra as i32); }
}

base class A {
  extend base: Cpp.Root;
  virtual fn F(unused self, x: Arg) -> i32 { return x.value; }
  virtual fn Tag(unused self) -> i32 { return 8; }
}

base class C {
  extend base: A;
  override fn F(unused self, x: i32) -> i32 { return 20 + x; }
  override fn Tag(unused self) -> i32 { return 9; }
}

class D {
  extend base: C;
  override fn F(unused self, x: i32) -> i32 { return 30 + x; }
}

inline Cpp '''c++
inline int Read(const Carbon::A* _Nonnull p) {
  Carbon::Arg x{};
  x.value = 7;
  x.extra = 100;
  return p->F(x);
}
inline int ReadTag(const Carbon::A* _Nonnull p) { return p->Tag(); }
''';

fn Inspect(p: A*) {
  Core.Print(p->F({.value = 7, .extra = 100}));
  Core.Print(Cpp.Read(p));
  Core.Print(p->Tag());
  Core.Print(Cpp.ReadTag(p));
}

fn Run() {
  var c: C = {.base = {.base = Cpp.Root.Root()}};
  var d: D = {.base = {.base = {.base = Cpp.Root.Root()}}};
  Inspect(&c);
  Inspect(&d);
}
