// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   make 1
//   10
//   make 2
//   drop 1
//   11
//   drop 2
//   12
//   3
//   make 4
//   drop 4
//   13
// KNOWN-FAIL: OUTPUT-MISMATCH Destroying a Cpp.Exception does not release the exception object, so it is never destroyed
//
// Assigning over a result destroys the exception that it held: when a second
// exception replaces the first one, and when a success replaces that. A result
// that nobody reads is destroyed with its statement.

import Core library "io";
import Cpp;

inline Cpp #'''c++
#include <cstdio>
struct Tracked {
  explicit Tracked(int i) : id(i) { std::printf("make %d\n", id); }
  Tracked(const Tracked& other) : id(other.id) { std::printf("copy %d\n", id); }
  ~Tracked() { std::printf("drop %d\n", id); }
  int id;
};
inline int Raise(int id) { throw Tracked(id); }
'''#;

fn Get(id: i32) -> Core.Result(i32, Cpp.Exception) {
  return Core.Result(i32, Cpp.Exception).Success(Cpp.Raise(id)?);
}
fn Replace() {
  var r: Core.Result(i32, Cpp.Exception) = Get(1);
  Core.Print(10);
  r = Get(2);
  Core.Print(11);
  r = Core.Result(i32, Cpp.Exception).Success(3);
  Core.Print(12);
  match (r) {
    case .Success(v: i32) => { Core.Print(v); }
    case .Failure(e: Cpp.Exception) => { e; Core.Print(-1); }
  }
}

fn Run() -> i32 {
  Replace();
  Get(4);
  Core.Print(13);
  return 0;
}
