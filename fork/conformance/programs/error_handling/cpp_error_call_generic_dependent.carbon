// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// KNOWN-FAIL: COMPILE-FAIL `?` on a C++ call that is resolved in the specific does not ask for its error
// EXPECT-STDOUT:
//   5
//   -1
//
// A checked generic function calls a C++ template with an argument of its own
// type, so the call is resolved when the generic one is called with a type. It
// asks for the error as in other code.

import Core library "io";
import Cpp;

inline Cpp '''c++
template <typename T>
int Check(T x) { if (x < 0) throw 1; return static_cast<int>(x); }
''';

alias Try = Core.Result(i32, Cpp.Exception);
fn Ask[T: Core.Copy & Core.Destroy](x: T) -> Try { return .Success(Cpp.Check(x)?); }
fn Show(r: Try) { if (let .Success(v: i32) = r) { Core.Print(v); } else { Core.Print(-1); } }

fn Run() -> i32 {
  Show(Ask(5 as i32)); Show(Ask(-5 as i32));
  return 0;
}
