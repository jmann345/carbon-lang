// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — exporting Carbon operator overloads into C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   200
//   100
//   200
//   100
//   201
//   101
//   202
//   102
//
// C++ has one type for `Cpp.E*` and `Core.Optional(Cpp.E*)`, so it can't tell which
// of these operators Carbon calls. Carbon calls the one for exactly the type of
// the operand, in each order of the impls, and not the one that it converts to.

import Core library "io";
import Cpp inline '''c++
struct E {};
''';

class X {}
impl X as Core.AddWith(Cpp.E*) where .Result = i32 {
  fn Op(unused self, unused other: Cpp.E*) -> i32 { return 200; }
}
impl X as Core.AddWith(Core.Optional(Cpp.E*)) where .Result = i32 {
  fn Op(unused self, unused other: Core.Optional(Cpp.E*)) -> i32 { return 100; }
}
impl X as Core.AddWith(Core.Optional(const Cpp.E*)) where .Result = i32 {
  fn Op(unused self, unused other: Core.Optional(const Cpp.E*)) -> i32 {
    return 900;
  }
}

impl X as Core.SubWith(Core.Optional(Cpp.E*)) where .Result = i32 {
  fn Op(unused self, unused other: Core.Optional(Cpp.E*)) -> i32 { return 100; }
}
impl X as Core.SubWith(Cpp.E*) where .Result = i32 {
  fn Op(unused self, unused other: Cpp.E*) -> i32 { return 200; }
}
impl X as Core.SubWith(Core.Optional(const Cpp.E*)) where .Result = i32 {
  fn Op(unused self, unused other: Core.Optional(const Cpp.E*)) -> i32 {
    return 900;
  }
}

impl X as Core.EqWith(Cpp.E*) {
  fn Equal(self, unused other: Cpp.E*) -> bool {
    Core.Print(201);
    return true;
  }
  fn NotEqual(self, unused other: Cpp.E*) -> bool {
    Core.Print(202);
    return true;
  }
}
impl X as Core.EqWith(Core.Optional(Cpp.E*)) {
  fn Equal(self, unused other: Core.Optional(Cpp.E*)) -> bool {
    Core.Print(101);
    return true;
  }
  fn NotEqual(self, unused other: Core.Optional(Cpp.E*)) -> bool {
    Core.Print(102);
    return true;
  }
}
impl X as Core.EqWith(Core.Optional(const Cpp.E*)) {
  fn Equal(self, unused other: Core.Optional(const Cpp.E*)) -> bool {
    Core.Print(901);
    return true;
  }
  fn NotEqual(self, unused other: Core.Optional(const Cpp.E*)) -> bool {
    Core.Print(902);
    return true;
  }
}

fn Run() -> i32 {
  let x: X = {};
  var e: Cpp.E = {};
  let optional: Core.Optional(Cpp.E*) = Core.Optional(Cpp.E*).Some(&e);
  Core.Print(x + &e);
  Core.Print(x + optional);
  Core.Print(x - &e);
  Core.Print(x - optional);
  let unused equal: bool = x == &e;
  let unused equal_optional: bool = x == optional;
  let unused different: bool = x != &e;
  let unused different_optional: bool = x != optional;
  return 0;
}
