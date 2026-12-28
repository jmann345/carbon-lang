// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   make 1
//   100
//   101
//   10
//   drop 1
//   11
// KNOWN-FAIL: OUTPUT-MISMATCH Destroying a Cpp.Exception does not release the exception object, so it is never destroyed
//
// An exception that several functions pass on with ? is one object. The locals of
// each function are destroyed on the way, and the object only at the end.

import Core library "io";
import Cpp;
inline Cpp #'''c++
#include <cstdio>
struct Tracked { int id;
  explicit Tracked(int i) : id(i) { std::printf("make %d\n", id); }
  Tracked(const Tracked& other) : id(other.id) { std::printf("copy %d\n", id); }
  ~Tracked() { std::printf("drop %d\n", id); }
};
inline int Raise(int id) { throw Tracked(id); }
'''#;

fn Get(id: i32) -> Core.Result(i32, Cpp.Exception) {
  return Core.Result(i32, Cpp.Exception).Success(Cpp.Raise(id)?);
}
class Local {
  var id: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(self.id); }
  }
}
fn Inner() -> Core.Result(i32, Cpp.Exception) {
  var unused local: Local = {.id = 100};
  return Core.Result(i32, Cpp.Exception).Success(Get(1)?);
}
fn Outer() -> Core.Result((), Cpp.Exception) {
  var unused local: Local = {.id = 101};
  Inner()?;
  return Core.Result((), Cpp.Exception).Success(());
}
fn Handle() {
  match (Outer()) {
    case .Success(_: ()) => { Core.Print(-1); }
    case .Failure(e: Cpp.Exception) => { e; Core.Print(10); }
  }
}

fn Run() -> i32 {
  Handle();
  Core.Print(11);
  return 0;
}
