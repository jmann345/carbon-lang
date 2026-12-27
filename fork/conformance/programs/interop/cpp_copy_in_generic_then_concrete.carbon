// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   11
//   11
//   11
//   11
//   10
//   20
//
// A C++ class is copied by its copy constructor, in a generic function and in
// a concrete one (docs/design/classes.md, "Operations performed field-wise"),
// also when a generic function copies the class first. `X` adds 1 in its copy
// constructor; `Y` is trivially copyable.

import Core library "io";
import Cpp;

inline Cpp '''c++
struct X {
  int v;
  X(int k) : v(k) {}
  X(const X& o) : v(o.v + 1) {}
};
struct Y { int v; };
inline Y MakeY(int v) { return Y{v}; }
''';

fn StructInGeneric[T: Core.Copy & Core.Destroy](x: T, c: Cpp.X) -> i32 {
  let s: {.a: T, .c: Cpp.X} = {.a = x, .c = c};
  var t: {.a: T, .c: Cpp.X} = s;
  return t.c.v;
}

fn StructInConcrete(s: {.a: bool, .c: Cpp.X}) -> i32 {
  var t: {.a: bool, .c: Cpp.X} = s;
  return t.c.v;
}

fn TupleInGeneric[T: Core.Copy & Core.Destroy](x: T, c: Cpp.X) -> i32 {
  let s: (T, Cpp.X) = (x, c);
  var t: (T, Cpp.X) = s;
  return t.1.v;
}

fn TupleInConcrete(s: (i32, Cpp.X)) -> i32 {
  var t: (i32, Cpp.X) = s;
  return t.1.v;
}

fn TrivialInGeneric[T: Core.Copy & Core.Destroy](x: T, c: Cpp.Y) -> i32 {
  let s: {.a: T, .c: Cpp.Y} = {.a = x, .c = c};
  var t: {.a: T, .c: Cpp.Y} = s;
  return t.c.v;
}

fn TrivialInConcrete(s: {.a: bool, .c: Cpp.Y}) -> i32 {
  var t: {.a: bool, .c: Cpp.Y} = s;
  return t.c.v;
}

fn Run() -> i32 {
  let x: Cpp.X = Cpp.X.X(10);
  Core.Print(StructInGeneric(true, x));
  let s: {.a: bool, .c: Cpp.X} = {.a = true, .c = x};
  Core.Print(StructInConcrete(s));
  Core.Print(TupleInGeneric(1 as i32, x));
  let p: (i32, Cpp.X) = (1, x);
  Core.Print(TupleInConcrete(p));
  Core.Print(TrivialInGeneric(true, Cpp.MakeY(10)));
  let y: {.a: bool, .c: Cpp.Y} = {.a = true, .c = Cpp.MakeY(20)};
  Core.Print(TrivialInConcrete(y));
  return 0;
}
