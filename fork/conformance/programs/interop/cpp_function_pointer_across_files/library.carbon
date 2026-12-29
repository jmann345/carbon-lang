// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "library";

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

fn Apply(f: Cpp.IntFn, n: i32) -> i32 { return f(n); }

fn ApplyToPoint(f: Cpp.PointFn, p: Cpp.callbacks.Point) -> i32 {
  var pair: Cpp.callbacks.Pair(i32) = Cpp.MakePair(100, 20);
  return f(p, &pair);
}

class Handler {
  var f: Cpp.IntFn;
  fn Handle(self, n: i32) -> i32 { return self.f(n); }
}

interface Named { fn Name() -> i32; }
impl Cpp.IntFn as Named { fn Name() -> i32 { return 1; } }

fn MakeSwap() -> Cpp.FnFn { return Cpp.GetSwap(); }
