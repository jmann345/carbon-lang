// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   12
//   1
//   10
//   42
//   9
//
// A Carbon method converts to a C++ pointer to a member function, which is equal
// to the one that C++ makes. C++ calls the method through it with its own
// calling convention, also if a parameter or the result is a class.

import Core library "io";
import Cpp;

class Pair { var a: i32; var b: i32; }

class Counter {
  var n: i32;
  fn Add(self, i: i32) -> i32 { return self.n + i; }
  fn Not(unused self, b: bool) -> bool { return not b; }
  fn Sum(self, p: Pair) -> i32 { return self.n + p.a + p.b; }
  fn Swap(self, p: Pair) -> Pair { return {.a = p.b + self.n, .b = p.a}; }
  fn Set(ref self, i: i32) { self.n = i; }
}

inline Cpp '''c++
using Carbon::Counter;
using Carbon::Pair;
using AddMember = int (Counter::*)(int) const;

inline int CallAdd(AddMember m, const Counter& c) {
  return m == &Counter::Add ? (c.*m)(5) : 100;
}
inline int CallNot(bool (Counter::*m)(bool) const, const Counter& c) {
  return (c.*m)(false) && !(c.*m)(true);
}
inline int CallSum(int (Counter::*m)(Pair) const, const Counter& c) {
  Pair p;
  p.a = 1;
  p.b = 2;
  return (c.*m)(p);
}
inline int CallSwap(Pair (Counter::*m)(Pair) const, const Counter& c) {
  Pair p;
  p.a = 2;
  p.b = -3;
  Pair q = (c.*m)(p);
  return q.a * 10 + q.b;
}
inline int CallSet(void (Counter::*m)(int) &, Counter& c) {
  (c.*m)(9);
  return c.n;
}
''';

fn Run() {
  var c: Counter = {.n = 7};
  let add: Cpp.AddMember = Counter.Add;
  Core.Print(Cpp.CallAdd(add, c));
  Core.Print(Cpp.CallNot(Counter.Not, c));
  Core.Print(Cpp.CallSum(Counter.Sum, c));
  Core.Print(Cpp.CallSwap(Counter.Swap, c));
  Core.Print(Cpp.CallSet(Counter.Set, ref c));
}
