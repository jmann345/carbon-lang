// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   0
//   -7
//   0
//   -7
//   0
//   -8
//   0
//   -8
//   1
//   2
//   3
//   -9
//
// A function of an impl can be an alias of a virtual function that has another
// return type than the interface declares (docs/design/generics/details.md, "`impl`
// members vs `interface` members"). The call finds the override for the object and
// converts its result once, also through a pointer to the base class and in a
// checked generic. Each `i64` is printed as two numbers, so that a wrong upper half
// shows.

import Core library "io";

interface GetLong { fn Get(self) -> i64; }

base class Shape {
  var n: i32;
  virtual fn Get32(self) -> i32 { return self.n; }
}
impl Shape as GetLong { alias Get = Shape.Get32; }
impl Shape as Core.ImplicitAs(i64) { alias Convert = Shape.Get32; }

class Derived {
  extend base: Shape;
  override fn Get32(self) -> i32 { return self.base.n - 1; }
}

fn PrintLong(n: i64) {
  Core.Print((n / 1000000000) as i32);
  Core.Print((n % 1000000000) as i32);
}
fn PrintGeneric[T: GetLong](object: T*) { PrintLong(object->(GetLong.Get)()); }

class Large { var a: i64; var b: i64; var c: i64; }
class Small {
  var n: i32;
  impl as Core.ImplicitAs(Large) {
    fn Convert(self) -> Large { return {.a = 1, .b = 2, .c = self.n as i64}; }
  }
}
interface GetLarge { fn Get(self) -> Large; }
base class Source {
  var n: i32;
  virtual fn GetSmall(self) -> Small { return {.n = self.n}; }
}
impl Source as GetLarge { alias Get = Source.GetSmall; }

fn Run() -> i32 {
  var shape: Shape = {.n = -7};
  PrintLong(shape.(GetLong.Get)());
  PrintGeneric(&shape);

  var derived: Derived = {.base = {.n = -7}};
  let base_pointer: Shape* = &derived;
  PrintLong(base_pointer->(GetLong.Get)());
  PrintGeneric(base_pointer);

  let source: Source = {.n = 3};
  let large: Large = source.(GetLarge.Get)();
  Core.Print(large.a as i32);
  Core.Print(large.b as i32);
  Core.Print(large.c as i32);

  let converted: Shape = {.n = -9};
  let long: i64 = converted;
  Core.Print(long as i32);
  return 0;
}
