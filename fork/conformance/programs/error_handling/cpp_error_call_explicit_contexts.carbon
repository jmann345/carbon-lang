// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// KNOWN-FAIL: COMPILE-FAIL a context that expects Core.Result(i32, Cpp.Exception) does not ask for the error: the i32 is not converted
// EXPECT-STDOUT:
//   1
//   -1
//   2
//   -2
//   -1
//
// A call asks for the error without `?` where Core.Result(S, Cpp.Exception) is
// expected: in a let, a var, an argument and a return. The value -2 stands
// between the argument and the return.

import Core library "io";
import Cpp;

inline Cpp '''c++
inline int Check(int n) { if (n < 0) throw 1; return n; }
''';

alias Try = Core.Result(i32, Cpp.Exception);
fn Return(n: i32) -> Try { return Cpp.Check(n); }
fn Show(r: Try) { if (let .Success(v: i32) = r) { Core.Print(v); } else { Core.Print(-1); } }

fn Run() -> i32 {
  let a: Try = Cpp.Check(1); Show(a);
  var b: Try = Cpp.Check(-1); Show(b);
  Show(Cpp.Check(2));
  Core.Print(-2);
  Show(Return(-3));
  return 0;
}
