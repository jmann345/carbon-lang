// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// KNOWN-FAIL: COMPILE-FAIL a declaration of type Core.Result(S, Cpp.Exception) does not ask a C++ call for the error
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
//   0
//   -1
//
// A pointer that can be null has three outcomes that stay apart: a pointer, a
// null pointer, which is a success, and an exception. "?" can't ask for the
// exception here, because S is Core.Optional(i32*), which has its own "?". So
// this program needs the explicit form.

import Core library "io";
import Cpp inline '''c++
inline int cell = 5;
inline int* Find(int n) {
  if (n < 0) throw 1;
  return n == 0 ? nullptr : &cell;
}
inline int Read(int* p) { return p ? *p : 0; }
''';

fn Report(n: i32) {
  let r: Core.Result(Core.Optional(i32*), Cpp.Exception) = Cpp.Find(n);
  match (r) {
    case .Success(p: Core.Optional(i32*)) => { Core.Print(Cpp.Read(p)); }
    case .Failure(unused e: Cpp.Exception) => { Core.Print(-1); }
  }
}
fn Run() -> i32 {
  Report(1);
  Report(0);
  Report(-1);
  return 0;
}
