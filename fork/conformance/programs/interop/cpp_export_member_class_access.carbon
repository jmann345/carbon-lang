// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   8
//   9
//   10
//   0
//
// A member class has a field of a C++ class with a protected default constructor
// and a public copy constructor. C++ copies objects of the member class. It can't
// construct one without a value, which is no error
// (https://eel.is/c++draft/class.default.ctor#2). It is the same for a generic
// member class, and if the enclosing class has something that C++ can't have.

import Core library "io";
import Cpp;

inline Cpp '''
class Part {
 public:
  explicit Part(int v) : v(v) {}
  int Get() const { return v; }
 protected:
  Part() : v(0) {}
  int v;
};
''';

class Outer {
  class Inner { var part: Cpp.Part; }
  class Box(T: type) { var value: T; }
  var a: i32;
}

class OuterWithTuple {
  var pair: (i32, i32);
  class Inner { var part: Cpp.Part; }
}

class OuterWithField {
  class Inner { var part: Cpp.Part; }
  var inner: Inner;
}

fn MakeInner(v: i32) -> Outer.Inner { return {.part = Cpp.Part.Part(v)}; }
fn MakeBox(v: i32) -> Outer.Box(Cpp.Part) { return {.value = Cpp.Part.Part(v)}; }
fn MakeWithTuple(v: i32) -> OuterWithTuple.Inner { return {.part = Cpp.Part.Part(v)}; }
fn MakeWithField(v: i32) -> OuterWithField { return {.inner = {.part = Cpp.Part.Part(v)}}; }

inline Cpp '''
int UseInner() { auto inner = Carbon::MakeInner(7); auto copy = inner; return copy.part.Get(); }
int UseBox() { auto box = Carbon::MakeBox(8); auto copy = box; return copy.value.Get(); }
int UseWithTuple() { auto inner = Carbon::MakeWithTuple(9); auto copy = inner; return copy.part.Get(); }
int UseWithField() { auto outer = Carbon::MakeWithField(10); auto copy = outer.inner; return copy.part.Get(); }
int CountConstructible() {
  return __is_constructible(decltype(Carbon::MakeInner(0))) + __is_constructible(decltype(Carbon::MakeBox(0))) +
         __is_constructible(decltype(Carbon::MakeWithTuple(0))) + __is_constructible(Carbon::OuterWithField);
}
''';

fn Run() -> i32 {
  Core.Print(Cpp.UseInner());
  Core.Print(Cpp.UseBox());
  Core.Print(Cpp.UseWithTuple());
  Core.Print(Cpp.UseWithField());
  Core.Print(Cpp.CountConstructible());
  return 0;
}
