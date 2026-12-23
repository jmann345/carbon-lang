// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   107
//   7042
//   12
//   -77
//
// C++ calls the functions of an `extend impl` as members of the Carbon class
// (F-044): a `ref self` method that writes to the object, a class function that
// returns an object, a method that returns a class in memory, a method whose
// parameter is wider than the interface's, and a method that C++ also has as an
// operator.

import Core library "io";
import Cpp;

class Big {
  var a: i64;
  var b: i64;
  var c: i64;
}

interface Counter {
  fn Make(start: i32) -> Self;
  fn Add(ref self: Self, by: i32);
  fn Get(self: Self) -> i32;
  fn Snapshot(self: Self) -> Big;
  fn Plus(self: Self, x: i32) -> i64;
}

class Count {
  var n: i32;
  extend impl as Counter {
    fn Make(start: i32) -> Self { return {.n = start}; }
    fn Add(ref self: Self, by: i32) { self.n += by; }
    fn Get(self: Self) -> i32 { return self.n; }
    fn Snapshot(self: Self) -> Big { return {.a = self.n, .b = 40, .c = 2}; }
    fn Plus(self: Self, x: i64) -> i64 { return x + self.n; }
  }
  extend impl as Core.Negate where .Result = i32 {
    fn Op(self: Self) -> i32 { return -self.n; }
  }
}

inline Cpp '''
int MakeAndAdd() { auto c = Carbon::Count::Make(3); c.Add(4); return c.Get(); }
int AddTo(Carbon::Count& c) { c.Add(100); return c.Get(); }
int UseBig(const Carbon::Count& c) {
  Carbon::Big b = c.Snapshot();
  return b.a * 1000 + b.b + b.c;
}
int UsePlus(const Carbon::Count* c) { return c->Plus(5); }
int UseNegate(const Carbon::Count& c) { return -c * 10 + c.Op(); }
''';

fn Run() -> i32 {
  Core.Print(Cpp.MakeAndAdd());
  var c: Count = Count.Make(7);
  var d: Count = Count.Make(7);
  Core.Print(Cpp.AddTo(ref d));
  Core.Print(Cpp.UseBig(c));
  Core.Print(Cpp.UsePlus(&c));
  Core.Print(Cpp.UseNegate(c));
  return 0;
}
