// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// KNOWN-FAIL: COMPILE-FAIL `?` on a C++ function that returns a `Carbon::expected` is taken as a request for the exception and rejected, instead of using the expected
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   6
//   103
//
// `?` on a C++ function that returns an expected uses that expected, as on a Carbon
// function that returns a `Core.Result`: the error of the caller is the i32, not a
// `Cpp.Exception`.

import Core library "io";
import Cpp inline '''c++
#include <carbon/expected.h>
inline Carbon::expected<int, int> Find(int n) {
  if (n < 0) return Carbon::unexpected<int>(-n);
  return n;
}
''';

fn Next(n: i32) -> Core.Result(i32, i32) {
  let found: i32 = Cpp.Find(n)?;
  return Core.Result(i32, i32).Success(found + 1);
}
fn Use(n: i32) {
  match (Next(n)) {
    case .Success(v: i32) => { Core.Print(v); }
    case .Failure(e: i32) => { Core.Print(100 + e); }
  }
}
fn Run() -> i32 {
  Use(5);
  Use(-3);
  return 0;
}
