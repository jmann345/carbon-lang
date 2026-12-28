// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: C++ interop — importing C++ templates, instantiating on Carbon types
// KNOWN-FAIL: LINK-FAIL the C++ thunk that a generic function of another library calls is not emitted
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   1
//
// A generic function calls a C++ function through a C++ thunk, because the C++
// function returns a `short` and is not `noexcept`. Another library calls the
// generic function, so the code for the call, and the thunk, are emitted there.

import Core library "io";
import Cpp inline '''c++
#ifndef LOG_H_
#define LOG_H_
struct Log { int lines = 0; };
inline short Next(Log& log) { return ++log.lines; }
#endif
''';
import library "mark";

fn Run() -> i32 {
  var log: Cpp.Log = Cpp.Log.Log();
  Core.Print(Mark(true, ref log));
  Core.Print(log.lines);
  return 0;
}
