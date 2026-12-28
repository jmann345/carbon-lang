// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   10
//   0
//   2
//   -1
//   3
//   10
//   0
//
// A void function gives Core.Result((), Cpp.Exception). What it did before it
// threw stays done, and the statement after the call does not run.

import Core library "io";
import Cpp inline '''c++
inline int calls = 0;
inline void Step(int n) {
  ++calls;
  if (n < 0) throw 42;
}
''';

fn Step(n: i32) -> Core.Result((), Cpp.Exception) {
  Cpp.Step(n)?;
  Core.Print(Cpp.calls);
  Core.Print(10);
  return Core.Result((), Cpp.Exception).Success(());
}
fn Report(n: i32) {
  match (Step(n)) {
    case .Success(unused v: ()) => { Core.Print(0); }
    case .Failure(unused e: Cpp.Exception) => {
      Core.Print(Cpp.calls);
      Core.Print(-1);
    }
  }
}
fn Run() -> i32 {
  Report(1);
  Report(-1);
  Report(1);
  return 0;
}
