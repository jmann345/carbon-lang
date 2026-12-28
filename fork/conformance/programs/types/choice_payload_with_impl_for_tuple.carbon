// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1001
//   1011
//   0
//   -21
//   -11
//   -1
//   0
//   2001
//   2011
//   0
//   -21
//   -11
//   -1
//   0
//   3001
//   0
//   -13
//   -1
//   0
//
// A choice copies and destroys a payload whose type is a struct or a tuple with
// the `Core.Copy` and the `Core.DestroyImpl` that the program has for that type
// (docs/design/ownership.md, rule 7). The parts of a payload are separate
// objects, so an `impl` for a tuple of the same types is not used for them.

import Core library "io";

class A { var n: i32; }

impl {.a: A} as Core.Copy {
  fn Op(self) -> Self {
    Core.Print(1000 + self.a.n);
    return {.a = {.n = self.a.n + 10}};
  }
}
impl {.a: A} as Core.DestroyImpl {
  fn Op(ref self) { Core.Print(-self.a.n); }
}

class B { var n: i32; }

impl (B, i32) as Core.Copy {
  fn Op(self) -> Self {
    Core.Print(2000 + self.0.n);
    return ({.n = self.0.n + 10}, self.1);
  }
}
impl (B, i32) as Core.DestroyImpl {
  fn Op(ref self) { Core.Print(-self.0.n); }
}

class C {
  var n: i32;
  impl as Core.Copy {
    fn Op(self) -> Self {
      Core.Print(3000 + self.n);
      return {.n = self.n + 12};
    }
  }
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.n); } }
}
impl (C, i32) as Core.DestroyImpl { fn Op(ref unused self) { Core.Print(-999); } }

choice InStruct { Some(s: {.a: A}), None }
choice InTuple { Some(t: (B, i32)), None }
choice TwoParts { Some(c: C, k: i32), None }

fn UseStruct() {
  var s: {.a: A} = {.a = {.n = 1}};
  var a: InStruct = InStruct.Some(s);
  var unused b: InStruct = a;
  Core.Print(0);
}

fn UseTuple() {
  var t: (B, i32) = ({.n = 1}, 2);
  var a: InTuple = InTuple.Some(t);
  var unused b: InTuple = a;
  Core.Print(0);
}

fn UseTwoParts() {
  var c: C = {.n = 1};
  var unused a: TwoParts = TwoParts.Some(c, 2);
  Core.Print(0);
}

fn Run() {
  UseStruct();
  Core.Print(0);
  UseTuple();
  Core.Print(0);
  UseTwoParts();
  Core.Print(0);
}
