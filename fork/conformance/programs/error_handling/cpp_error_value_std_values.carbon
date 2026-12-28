// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// KNOWN-FAIL: COMPILE-FAIL a call that asks for the error supports only a scalar or void result
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   6
//   1
//   4
//   0
//   2
//   1
//   0
//   0
//   -1
//
// std::array, std::pair and std::optional. An empty optional is a success, not
// an error.

import Core library "io";
import Cpp inline '''c++
#include <array>
#include <optional>
#include <utility>
using Triple = std::array<int, 3>;
using Pair = std::pair<char, double>;
using Maybe = std::optional<int>;
inline void Check(int n) { if (n < 0) throw 1; }
inline Triple MakeTriple(int n) { Check(n); return {n, n + 1, n + 2}; }
inline Pair MakePair(int n) { Check(n); return {'p', n + 0.5}; }
inline Maybe MakeMaybe(int n) { Check(n); return n == 0 ? Maybe() : Maybe(n); }
inline int Last(const Triple& t) { return t[2]; }
inline bool IsHalfMore(const Pair& p, int n) { return p.first == 'p' && p.second == n + 0.5; }
''';

fn Read(n: i32) -> Core.Result((), Cpp.Exception) {
  Core.Print(Cpp.Last(Cpp.MakeTriple(n)?));
  let pair: Cpp.Pair = Cpp.MakePair(n)?;
  if (Cpp.IsHalfMore(pair, n)) { Core.Print(1); }
  let maybe: Cpp.Maybe = Cpp.MakeMaybe(n)?;
  match (maybe) {
    case .Some(v: i32) => { Core.Print(v); }
    case .None => { Core.Print(0); }
  }
  return Core.Result((), Cpp.Exception).Success(());
}
fn Report(n: i32) {
  match (Read(n)) {
    case .Success(unused v: ()) => { Core.Print(0); }
    case .Failure(unused e: Cpp.Exception) => { Core.Print(-1); }
  }
}
fn Run() -> i32 {
  Report(4);
  Report(0);
  Report(-4);
  return 0;
}
