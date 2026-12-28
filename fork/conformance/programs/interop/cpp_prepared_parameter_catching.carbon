// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// COMPILE-ARGS: --cpp-exceptions=catch
// KNOWN-FAIL: OUTPUT-MISMATCH a call with `?` copies the argument, and both objects are destroyed
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1011

import Core library "io";
import Cpp;

class Ticket {
  var id: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(1000 + self.id); }
  }
}

fn Make(n: i32) -> Ticket { return {.id = n}; }

inline Cpp '''c++
int Take(Carbon::Ticket a, int n) {
  a.id += n;
  if (n < 0) throw 1;
  return a.id;
}
''';

fn Try() -> Core.Result(i32, Cpp.Exception) {
  return Core.Result(i32, Cpp.Exception).Success(Cpp.Take(Make(1), 10)?);
}

fn Run() -> i32 {
  let unused result: Core.Result(i32, Cpp.Exception) = Try();
  return 0;
}
