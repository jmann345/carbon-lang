// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// KNOWN-FAIL: COMPILE-FAIL a call that asks for the error supports only a scalar or void result
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   4
//   1
//   1
//   9
//   1
//   0
//   -1
//
// A plain struct, one with padding inside and at its end, an over-aligned one,
// which has to be at an aligned address, and an empty one.

import Core library "io";
import Cpp inline '''c++
#include <cstdint>
struct Point { int x; int y; };
struct Padded { char a; long long b; char c; };
struct alignas(64) Wide { char tag; int last; };
struct Empty {};
inline void Check(int n) { if (n < 0) throw 1; }
inline Point MakePoint(int n) { Check(n); return {n, n + 1}; }
inline Padded MakePadded(int n) { Check(n); return {'a', 1LL << 40, 'c'}; }
inline Wide MakeWide(int n) { Check(n); return {'w', 9}; }
inline Empty MakeEmpty(int n) { Check(n); return {}; }
inline bool IsRight(const Padded& p) { return p.a == 'a' && p.b == 1LL << 40 && p.c == 'c'; }
inline bool IsAligned(const Wide& w) { return reinterpret_cast<uintptr_t>(&w) % 64 == 0; }
inline int Take(Empty) { return 1; }
''';

fn Read(n: i32) -> Core.Result((), Cpp.Exception) {
  let point: Cpp.Point = Cpp.MakePoint(n)?;
  Core.Print(point.x);
  Core.Print(point.y);
  let padded: Cpp.Padded = Cpp.MakePadded(n)?;
  if (Cpp.IsRight(padded)) { Core.Print(1); }
  let wide: Cpp.Wide = Cpp.MakeWide(n)?;
  if (Cpp.IsAligned(wide)) { Core.Print(1); }
  Core.Print(wide.last);
  Core.Print(Cpp.Take(Cpp.MakeEmpty(n)?));
  return Core.Result((), Cpp.Exception).Success(());
}
fn Report(n: i32) {
  match (Read(n)) {
    case .Success(unused v: ()) => { Core.Print(0); }
    case .Failure(unused e: Cpp.Exception) => { Core.Print(-1); }
  }
}
fn Run() -> i32 {
  Report(3);
  Report(-3);
  return 0;
}
