// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   9
//   1
//   0
//   0
//   1
// KNOWN-FAIL: COMPILE-FAIL Cpp.Exception has no members: Message and TypeName are not implemented
//
// Carbon reads the message and the type name (error_handling.md,
// "Cpp.Exception"). A std::exception with an empty message has a message of size
// 0. An int has no message.

import Core library "io";
import Cpp;

inline Cpp #'''c++
#include <stdexcept>
inline int Raise(int kind) {
  switch (kind) {
    case 0: throw std::runtime_error("bad input");
    case 1: throw std::runtime_error("");
    case 2: throw 42;
  }
  return kind;
}
'''#;

fn Get(id: i32) -> Core.Result(i32, Cpp.Exception) {
  return Core.Result(i32, Cpp.Exception).Success(Cpp.Raise(id)?);
}
fn Show(kind: i32) {
  match (Get(kind)) {
    case .Success(v: i32) => { Core.Print(v); }
    case .Failure(e: Cpp.Exception) => {
      let message: Core.Optional(str) = e.Message();
      if (message.HasValue()) {
        Core.Print(1);
        Core.Print(message.Get().Size() as i32);
      } else { Core.Print(0); }
      if (kind == 2 and e.TypeName().Size() > 0) { Core.Print(1); }
    }
  }
}

fn Run() -> i32 {
  Show(0);
  Show(1);
  Show(2);
  return 0;
}
