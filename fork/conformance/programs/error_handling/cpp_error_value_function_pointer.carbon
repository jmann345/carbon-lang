// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// KNOWN-FAIL: COMPILE-FAIL a call that asks for the error supports only a scalar or void result, and a function pointer does not count as a scalar
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   0
//   -1
//
// A pointer to a function is a result like any other pointer: Carbon gives it
// back to C++, which calls it.

import Core library "io";
import Cpp inline '''c++
using Function = int (*)();
inline int Three() { return 3; }
inline Function _Nonnull Choose(int n) { if (n < 0) throw 1; return &Three; }
inline int Call(Function _Nonnull f) { return f(); }
''';

fn Use(n: i32) -> Core.Result((), Cpp.Exception) {
  Core.Print(Cpp.Call(Cpp.Choose(n)?));
  return Core.Result((), Cpp.Exception).Success(());
}
fn Report(n: i32) {
  match (Use(n)) {
    case .Success(unused v: ()) => { Core.Print(0); }
    case .Failure(unused e: Cpp.Exception) => { Core.Print(-1); }
  }
}
fn Run() -> i32 {
  Report(1);
  Report(-1);
  return 0;
}
