// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// COMPILE-ARGS: --clang-arg=-std=c++23
// KNOWN-FAIL: COMPILE-FAIL `?` on a C++ function that returns a reference is rejected with `catching thunk ... could not be built`, which does not name the reason
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   -1
//
// `std::expected::value()` returns a reference, and throws
// `std::bad_expected_access` if there is no value. `?` turns that into the
// `Cpp.Exception` of the result.

import Core library "io";
import Cpp inline '''c++
#include <expected>
inline const int& Value(int n) {
  static std::expected<int, int> x;
  x = n;
  if (n < 0) x = std::unexpected(-n);
  return x.value();
}
''';

fn Value(n: i32) -> Core.Result(i32, Cpp.Exception) {
  return Core.Result(i32, Cpp.Exception).Success(Cpp.Value(n)?);
}
fn Use(n: i32) {
  match (Value(n)) {
    case .Success(v: i32) => { Core.Print(v); }
    case .Failure(unused e: Cpp.Exception) => { Core.Print(-1); }
  }
}
fn Run() -> i32 {
  Use(3);
  Use(-3);
  return 0;
}
