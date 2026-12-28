// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// KNOWN-FAIL: COMPILE-FAIL a call through a C++ function pointer with `?` is a TODO of the compiler
// EXPECT-STDOUT:
//   4
//   -1
//
// A call through a C++ function pointer can throw like a call by name. The
// pointer is a variable and the result of another call.

import Core library "io";
import Cpp;

inline Cpp '''c++
inline int Check(int n) { if (n < 0) throw 1; return n; }
using Pointer = int (*)(int);
inline Pointer pointer = &Check;
inline Pointer Get() noexcept { return &Check; }
''';

alias Try = Core.Result(i32, Cpp.Exception);
fn Variable(n: i32) -> Try { return .Success(Cpp.pointer(n)?); }
fn Returned(n: i32) -> Try { return .Success(Cpp.Get()(n)?); }
fn Show(r: Try) { if (let .Success(v: i32) = r) { Core.Print(v); } else { Core.Print(-1); } }

fn Run() -> i32 {
  Show(Variable(4)); Show(Returned(-4));
  return 0;
}
