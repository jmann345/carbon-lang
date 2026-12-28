// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   caught 10000
//   made 10000
//   most alive at once 1
//   alive 0
// KNOWN-FAIL: OUTPUT-MISMATCH Destroying a Cpp.Exception does not release the exception object, so it is never destroyed
//
// Carbon catches ten thousand exceptions and drops each one before the next. At
// most one exception object is alive at any time, and none at the end.

import Core library "io";
import Cpp;

inline Cpp #'''c++
#include <cstdio>
inline int made = 0, alive = 0, most = 0;
struct Counted {
  Counted() { Add(); }
  Counted(const Counted&) { Add(); }
  ~Counted() { --alive; }
  static void Add() {
    ++made;
    ++alive;
    if (alive > most) most = alive;
  }
};
inline int Raise(int id) { throw Counted(); }
inline void Report(int caught) noexcept {
  std::printf("caught %d\nmade %d\n", caught, made);
  std::printf("most alive at once %d\nalive %d\n", most, alive);
}
'''#;

fn Get(id: i32) -> Core.Result(i32, Cpp.Exception) {
  return Core.Result(i32, Cpp.Exception).Success(Cpp.Raise(id)?);
}
fn Step(id: i32) -> i32 {
  match (Get(id)) {
    case .Success(_: i32) => { return 0; }
    case .Failure(e: Cpp.Exception) => { e; return 1; }
  }
  return 0;
}

fn Run() -> i32 {
  var caught: i32 = 0;
  var i: i32 = 0;
  while (i < 10000) {
    caught += Step(i);
    ++i;
  }
  Cpp.Report(caught);
  return 0;
}
