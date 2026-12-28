// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
//   -1
//   6
//
// The function throws after it has evaluated its return value, in the
// destructor of a local variable. The call failed, so the value must not
// arrive.

import Core library "io";
import Cpp inline '''c++
struct Guard {
  bool fail;
  ~Guard() noexcept(false) { if (fail) throw 1; }
};
inline int Compute(int n, bool fail) {
  Guard guard{fail};
  return n;
}
''';

fn Compute(n: i32, fail: bool) -> Core.Result(i32, Cpp.Exception) {
  return Core.Result(i32, Cpp.Exception).Success(Cpp.Compute(n, fail)?);
}
fn Report(n: i32, fail: bool) {
  match (Compute(n, fail)) {
    case .Success(v: i32) => { Core.Print(v); }
    case .Failure(unused e: Cpp.Exception) => { Core.Print(-1); }
  }
}
fn Run() -> i32 {
  Report(5, false);
  Report(5, true);
  Report(6, false);
  return 0;
}
