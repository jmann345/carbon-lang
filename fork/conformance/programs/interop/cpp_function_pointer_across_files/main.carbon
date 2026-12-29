// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   8
//   123
//   10
//   15
//   1
//   21
//
// The library has C++ function pointer types in the signatures of functions, as
// a field, and in an impl. Each is the same type here, where the C++ code
// declares the same, as if both files included one header.

import Core library "io";
import library "library";
import Cpp inline '''c++
namespace callbacks {
struct Point {
  int x;
  int Get() const { return x; }
};
template <class T>
struct Pair {
  T first;
  T second;
};
}  // namespace callbacks

using IntFn = int (*)(int);
using PointFn = int (*)(const callbacks::Point&, callbacks::Pair<int>*);
// A function that takes a function and returns one.
using FnFn = IntFn (*)(IntFn);

inline callbacks::Point MakePoint(int x) { return {x}; }
inline callbacks::Pair<int> MakePair(int first, int second) {
  return {first, second};
}
inline int Twice(int n) { return 2 * n; }
inline int Thrice(int n) { return 3 * n; }
inline int Sum(const callbacks::Point& p, callbacks::Pair<int>* q) {
  return p.x + q->first + q->second;
}
inline IntFn Swap(IntFn f) { return f == &Twice ? &Thrice : &Twice; }

inline IntFn GetTwice() { return &Twice; }
inline PointFn GetSum() { return &Sum; }
inline FnFn GetSwap() { return &Swap; }
''';

fn CarbonTimesThree(n: i32) -> i32 { return 3 * n; }

fn Run() {
  Core.Print(Apply(Cpp.GetTwice(), 4));
  Core.Print(ApplyToPoint(Cpp.GetSum(), Cpp.MakePoint(3)));

  var handler: Handler = {.f = Cpp.GetTwice()};
  Core.Print(handler.Handle(5));
  handler.f = CarbonTimesThree;
  Core.Print(handler.f(5));

  Core.Print(Cpp.IntFn.(Named.Name)());
  let swap: Cpp.FnFn = MakeSwap();
  Core.Print(swap(Cpp.GetTwice())(7));
}
