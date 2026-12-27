// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   127
//   127
//
// Both callers use the signature taking Arg. The override takes i32,
// so the conversion adds 100 to 7 before the body adds 20.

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

base class C {
  extend base: A;
  override fn F(unused self, x: i32) -> i32 { return 20 + x; }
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
  var c: C = {.base = {.base = Cpp.Root.Root()}};
  Inspect(&c);
}
