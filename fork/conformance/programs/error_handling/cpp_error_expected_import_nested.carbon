// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// COMPILE-ARGS: --clang-arg=-std=c++23
// KNOWN-FAIL: COMPILE-FAIL `match` on the result of a C++ function that returns an expected is rejected: the expected is an ordinary C++ class in Carbon, not a `Core.Result`
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   4
//   107
//   202
//
// The value of an expected is itself an expected, so it is a `Core.Result` in a
// `Core.Result`. 100 marks the inner error and 200 the outer one.

import Core library "io";
import Cpp inline '''c++
#include <expected>
using Inner = std::expected<int, int>;
inline std::expected<Inner, int> Make(int n) {
  if (n < 0) return std::unexpected(-n);
  if (n > 5) return Inner(std::unexpected(n));
  return Inner(n);
}
''';

fn Use(n: i32) {
  match (Cpp.Make(n)) {
    case .Success(inner: Core.Result(i32, i32)) => {
      match (inner) {
        case .Success(v: i32) => { Core.Print(v); }
        case .Failure(e: i32) => { Core.Print(100 + e); }
      }
    }
    case .Failure(e: i32) => { Core.Print(200 + e); }
  }
}
fn Run() -> i32 {
  Use(4);
  Use(7);
  Use(-2);
  return 0;
}
