// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// COMPILE-ARGS: --clang-arg=-std=c++23
// KNOWN-FAIL: COMPILE-FAIL `match` on the result of a C++ function that returns an expected is rejected: the expected is an ordinary C++ class in Carbon, not a `Core.Result`
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   104
//   7
//   104
//   1
//   102
//   0
//
// A C++ function that returns `std::expected` or `Carbon::expected` is a function
// that returns `Core.Result` in Carbon: for void, bool, int and an `enum class` as
// the error (B = 4). A default-constructed `std::expected` holds the value 0. An
// error prints 100 + error.

import Core library "io";
import Cpp inline '''c++
#include <carbon/expected.h>
#include <expected>
enum class Cause { A = 3, B = 4 };
inline int Number(Cause c) { return static_cast<int>(c); }
inline std::expected<void, int> Void(int n) {
  if (n < 0) return std::unexpected(-n);
  return {};
}
inline std::expected<int, Cause> Enum(int n) {
  if (n < 0) return std::unexpected(Cause::B);
  return n;
}
inline Carbon::expected<bool, int> Bool(int n) {
  if (n < 0) return Carbon::unexpected<int>(-n);
  return n > 0;
}
inline std::expected<int, int> Default() { return {}; }
''';

fn Void(n: i32) {
  match (Cpp.Void(n)) {
    case .Success(unused v: ()) => { Core.Print(1); }
    case .Failure(e: i32) => { Core.Print(100 + e); }
  }
}
fn Enum(n: i32) {
  match (Cpp.Enum(n)) {
    case .Success(v: i32) => { Core.Print(v); }
    case .Failure(e: Cpp.Cause) => { Core.Print(100 + Cpp.Number(e)); }
  }
}
fn Bool(n: i32) {
  match (Cpp.Bool(n)) {
    case .Success(v: bool) => { Core.Print(if v then 1 else 0); }
    case .Failure(e: i32) => { Core.Print(100 + e); }
  }
}
fn Run() -> i32 {
  Void(1);
  Void(-4);
  Enum(7);
  Enum(-1);
  Bool(1);
  Bool(-2);
  match (Cpp.Default()) {
    case .Success(v: i32) => { Core.Print(v); }
    case .Failure(e: i32) => { Core.Print(100 + e); }
  }
  return 0;
}
