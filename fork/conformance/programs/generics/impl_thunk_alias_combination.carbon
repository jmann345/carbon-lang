// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   0
//   -5
//   0
//   -6
//   0
//   -4
//   0
//   -7
//   0
//   -8
//   0
//   -8
//   0
//   -7
//
// An alias of a builtin can supply a constant array bound. An alias of
// a virtual function must dispatch and widen the signed result even when
// the override itself needs a thunk in the vtable.

import Core library "io";

fn PrintParts(n: i64) {
  Core.Print((n / 1000000000) as i32);
  Core.Print((n % 1000000000) as i32);
}

fn NegateInt(n: i32) -> i32 = "int.snegate";
interface Negate { fn Op(n: i32) -> i64; }
class Source {}
impl Source as Negate { alias Op = NegateInt; }

fn InTemplate[template T: type](unused x: T) -> i64 { return T.(Negate.Op)(6); }
fn InGeneric[T: Negate](unused x: T) -> i64 { return T.(Negate.Op)(4); }

base class Base {
  var n: i32;
  virtual fn Narrow(self) -> i32 { return self.n; }
  virtual fn Wide(self) -> i64 { return self.n as i64; }
}
class Derived {
  extend base: Base;
  override fn Narrow(self) -> i32 { return -self.base.n; }
  override fn Wide(self) -> i32 { return -self.base.n - 1; }
}

interface Get { fn Value(self) -> i64; }
interface Other { fn Value(self) -> i64; }
impl Base as Get { alias Value = Base.Narrow; }
impl Derived as Get { alias Value = Derived.Wide; }
impl Base as Other { alias Value = Base.Wide; }
impl Derived as Other { alias Value = Derived.Narrow; }

fn ByValue[T: Get](x: T) -> i64 { return x.(Get.Value)(); }
fn ByPointer[T: Other](p: T*) -> i64 { return p->(Other.Value)(); }

fn Run() -> i32 {
  var numbers: array(i32, Source.(Negate.Op)(-3)) = (3, 4, 5);
  let negated: i64 = Source.(Negate.Op)(numbers[2]);
  PrintParts(negated);
  PrintParts(InTemplate({} as Source));
  PrintParts(InGeneric({} as Source));

  var d: Derived = {.base = {.n = 7}};
  let p: Base* = &d;
  PrintParts(ByValue(*p));
  PrintParts(ByValue(d));
  PrintParts(ByPointer(p));
  PrintParts(ByPointer(&d));
  return 0;
}
