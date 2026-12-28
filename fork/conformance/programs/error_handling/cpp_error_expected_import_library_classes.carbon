// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// COMPILE-ARGS: --clang-arg=-std=c++23
// KNOWN-FAIL: COMPILE-FAIL `match` on the result of a C++ function that returns an expected is rejected: the expected is an ordinary C++ class in Carbon, not a `Core.Result`
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   40
//   105
//
// Classes of the C++ library: a `std::string` as the value, long enough to own memory
// (40), and a `std::error_code` (EIO = 5) as the error.

import Core library "io";
import Cpp inline '''c++
#include <expected>
#include <string>
#include <system_error>
inline std::expected<std::string, std::error_code> Text(int n) {
  if (n < 0) return std::unexpected(std::make_error_code(std::errc::io_error));
  return std::string(n, 'v');
}
inline int Size(const std::string& s) { return static_cast<int>(s.size()); }
''';

fn Text(n: i32) {
  match (Cpp.Text(n)) {
    case .Success(v: Cpp.std.string) => { Core.Print(Cpp.Size(v)); }
    case .Failure(e: Cpp.std.error_code) => { Core.Print(100 + e.value()); }
  }
}
fn Run() -> i32 {
  Text(40);
  Text(-1);
  return 0;
}
