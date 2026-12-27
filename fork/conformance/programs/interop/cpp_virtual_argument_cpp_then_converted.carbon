// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   47
//   47
//   127
//   127
//   137
//   137
//
// C++ first overrides A's class parameter without conversion. Carbon
// then imports Child and installs two successive overrides taking i32.
// Each pair compares a Carbon and C++ call through A.

import Core library "io";
import Cpp inline '''c++
struct Root { virtual ~Root() {} };
''';

class Arg { var value: i32; }

impl Arg as Core.ImplicitAs(i32) {
  fn Convert(self) -> i32 { return self.value + 100; }
}

base class A {
  extend base: Cpp.Root;
  virtual fn F(unused self, x: Arg) -> i32 { return x.value; }
}

inline Cpp '''c++
struct Child : Carbon::A {
  int F(Carbon::Arg x) const override { return 40 + x.value; }
};
''';

base class C {
  extend base: Cpp.Child;
  override fn F(unused self, x: i32) -> i32 { return 20 + x; }
}

class D {
  extend base: C;
  override fn F(unused self, x: i32) -> i32 { return 30 + x; }
}

inline Cpp '''c++
inline int Read(const Carbon::A* _Nonnull p) {
  Carbon::Arg x{};
  x.value = 7;
  return p->F(x);
}
''';

fn Inspect(p: A*) {
  Core.Print(p->F({.value = 7}));
  Core.Print(Cpp.Read(p));
}

fn Run() {
  var child: Cpp.Child = Cpp.Child.Child();
  var c: C = {.base = Cpp.Child.Child()};
  var d: D = {.base = {.base = Cpp.Child.Child()}};
  Inspect(&child);
  Inspect(&c);
  Inspect(&d);
}
