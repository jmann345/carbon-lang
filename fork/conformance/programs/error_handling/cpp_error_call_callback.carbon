// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// EXPECT-STDOUT:
//   52
//   51
//   50
//   -50
//   -51
//   -52
//   500
//   577
//   101
//   505
//   101
//   577
//   102
//   0
//
// C++ calls Carbon, which calls C++ that throws. First, three frames of each
// language are on the stack: the Carbon function nearest to the throw makes it
// a value, and the outer ones return normally. Then the call of Carbon comes
// from a C++ handler, before `throw;`, and from a destructor that runs during
// unwinding. The outer exception goes on, and none is left at the end.

import Core library "io";
import Cpp;

fn Inner(n: i32) -> i32;

inline Cpp '''c++
#include <cstdio>
#include <exception>

struct Obj {
  int id;
  Obj(int i) : id(i) { std::printf("%d\\n", id); }
  ~Obj() { std::printf("%d\\n", -id); }
};
inline int Deep(int n) {
  if (n < 0) throw 9;
  if (n >= 5) return n;
  Obj o(50 + n);
  if (n == 0) throw 1;
  return Carbon::Inner(n - 1);
}
struct Guard { int n; ~Guard() { std::printf("%d\\n", 500 + Carbon::Inner(n)); } };
inline int InHandler(int n) {
  try {
    try { throw 1; } catch (int) { { Guard guard{n}; } throw; }
  } catch (int e) { return 100 + e; }
}
inline int InUnwinding(int n) {
  try { Guard guard{n}; throw 2; } catch (int e) { return 100 + e; }
}
inline int Left() { return std::uncaught_exceptions() + !!std::current_exception(); }
''';

fn Ask(n: i32) -> Core.Result(i32, Cpp.Exception) { return .Success(Cpp.Deep(n)?); }
fn Inner(n: i32) -> i32 {
  match (Ask(n)) {
    case .Success(v: i32) => { return v; }
    case .Failure(unused e: Cpp.Exception) => { return if n == 0 then 500 else 77; }
  }
  return 0;
}

fn Run() -> i32 {
  Core.Print(Inner(2));
  Core.Print(Cpp.InHandler(-6)); Core.Print(Cpp.InHandler(5)); Core.Print(Cpp.InUnwinding(-7));
  Core.Print(Cpp.Left());
  return 0;
}
