// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1234
//   1234
//   1234
//   17
//   7123
//   7123
//   123
//   12
//   40
//   345
//   ccc
//   dddddd
//
// C++ has a parameter for each part of a tuple or struct pattern, and none for a
// pattern without parts (F-085).

import Core library "io";
import Cpp;

fn Tuple((a: i32, b: i32), c: i32, (d: i32,)) -> i32 {
  return a * 1000 + b * 100 + c * 10 + d;
}
fn Struct({a: i32, .y = b: i32}, c: i32, {.z = d: i32}) -> i32 {
  return a * 1000 + b * 100 + c * 10 + d;
}
fn Nested((a: i32, {.x = (b: i32, ()), .y = c: i32}), {}, d: i32) -> i32 {
  return a * 1000 + b * 100 + c * 10 + d;
}
fn Reference((a: i32, ref b: i32), c: i32) { b = a + c; }
fn StructReference({.n = n: i32, .to = ref to: i32}) { to += n; }

base class Shape {
  var size: i32;
  fn Shape((a: i32, b: i32), c: i32) -> Self {
    return {.size = a * 100 + b * 10 + c};
  }
  fn Method(self, (a: i32, b: i32), c: i32) -> i32 {
    return self.size * 1000 + a * 100 + b * 10 + c;
  }
  virtual fn Virtual(self, {.a = a: i32, .b = b: i32}, c: i32) -> i32 {
    return self.size * 1000 + a * 100 + b * 10 + c;
  }
}

class Holder(T: type) {
  fn Sum((a: i32, b: i32)) -> i32 { return a * 10 + b; }
}
alias IntHolder = Holder(i32);

fn CompileTime(generic N: i32, (a: i32, b: i32)) -> i32 { return N * (a + b); }
fn Deduced[T: Core.As(i32)]((a: T, b: T), c: T) -> i32 {
  return (a as i32) * 100 + (b as i32) * 10 + (c as i32);
}

class Printed {
  var n: i32;
  fn Make(n: i32) -> Printed { return {.n = n}; }
}
impl Printed as Core.Copy {
  fn Op(self) -> Printed {
    Core.PrintChar('c');
    return {.n = self.n};
  }
}
impl Printed as Core.DestroyImpl {
  fn Op(unused ref self) { Core.PrintChar('d'); }
}
// As for three plain `var` parameters, each object of C++ is copied once.
fn CopiesEachPart((var unused a: Printed, var unused b: Printed),
                  var unused c: Printed) {
  Core.PrintChar('\n');
}

inline Cpp '''c++
inline int UseTuple() { return Carbon::Tuple(1, 2, 3, 4); }
inline int UseStruct() { return Carbon::Struct(1, 2, 3, 4); }
inline int UseNested() { return Carbon::Nested(1, 2, 3, 4); }
inline int UseReference() {
  int n = 0;
  Carbon::Reference(3, n, 4);
  Carbon::StructReference(10, n);
  return n;
}
inline Carbon::Shape MakeShape() { return Carbon::Shape(0, 0, 7); }
inline int UseMethod() { return MakeShape().Method(1, 2, 3); }
inline int UseVirtual() { return MakeShape().Virtual(1, 2, 3); }
inline int UseConstructor() { return Carbon::Shape(1, 2, 3).size; }
inline int UseHolder() { return Carbon::IntHolder::Sum(1, 2); }
inline int UseCompileTime() { return Carbon::CompileTime<8>(2, 3); }
inline int UseDeduced() { return Carbon::Deduced(3, 4, 5); }
inline void UseCopies() {
  Carbon::CopiesEachPart(Carbon::Printed::Make(1), Carbon::Printed::Make(2),
                         Carbon::Printed::Make(3));
}
''';

fn Run() {
  Core.Print(Cpp.UseTuple());
  Core.Print(Cpp.UseStruct());
  Core.Print(Cpp.UseNested());
  Core.Print(Cpp.UseReference());
  Core.Print(Cpp.UseMethod());
  Core.Print(Cpp.UseVirtual());
  Core.Print(Cpp.UseConstructor());
  Core.Print(Cpp.UseHolder());
  Core.Print(Cpp.UseCompileTime());
  Core.Print(Cpp.UseDeduced());
  Cpp.UseCopies();
  Core.PrintChar('\n');
}
