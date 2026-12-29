// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#ifndef CARBON_FORK_CONFORMANCE_PROGRAMS_INTEROP_CPP_FUNCTION_POINTER_ACROSS_FILES_CALLBACKS_H_
#define CARBON_FORK_CONFORMANCE_PROGRAMS_INTEROP_CPP_FUNCTION_POINTER_ACROSS_FILES_CALLBACKS_H_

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

#endif  // CARBON_FORK_CONFORMANCE_PROGRAMS_INTEROP_CPP_FUNCTION_POINTER_ACROSS_FILES_CALLBACKS_H_
