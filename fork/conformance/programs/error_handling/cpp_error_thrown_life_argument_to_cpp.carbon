// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
// KNOWN-FAIL: COMPILE-FAIL A Cpp.Exception does not convert to a C++ parameter of type Carbon::Exception
//
// Carbon passes a caught exception to a C++ function, which rethrows the same
// object (error_handling.md, "Cpp.Exception": "by passing it to C++ code").

import Core library "io";
import Cpp;

inline Cpp #'''c++
#include <carbon/expected.h>
struct Tagged { int id; };
inline int Raise(int id) { throw Tagged{id}; }
inline int IdOf(Carbon::Exception e) {
  try { e.rethrow(); }
  catch (const Tagged& tagged) { return tagged.id; }
}
'''#;

fn Get(id: i32) -> Core.Result(i32, Cpp.Exception) {
  return Core.Result(i32, Cpp.Exception).Success(Cpp.Raise(id)?);
}

fn Run() -> i32 {
  match (Get(7)) {
    case .Success(_: i32) => { return 1; }
    case .Failure(e: Cpp.Exception) => { Core.Print(Cpp.IdOf(e)); }
  }
  return 0;
}
