// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   make 1
//   10
//   11
//   drop 1
//   12
// KNOWN-FAIL: OUTPUT-MISMATCH Destroying a Cpp.Exception does not release the exception object, so it is never destroyed
//
// Copies of a Cpp.Exception share the exception object, also a copy in a class: no
// C++ copy constructor runs. The object outlives the copy in CopyOnce and the
// result that is overwritten, and is destroyed once, with the class.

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
class Report {
  var id: i32;
  var error: Cpp.Exception;
}
fn CopyOnce(e: Cpp.Exception) {
  var inner: Cpp.Exception = e;
  inner;
  Core.Print(10);
}
fn Share() {
  var r: Core.Result(i32, Cpp.Exception) = Get(1);
  match (r) {
    case .Success(v: i32) => { Core.Print(v); }
    case .Failure(e: Cpp.Exception) => {
      CopyOnce(e);
      var report: Report = {.id = 11, .error = e};
      r = Core.Result(i32, Cpp.Exception).Success(0);
      Core.Print(report.id);
    }
  }
}

fn Run() -> i32 {
  Share();
  Core.Print(12);
  return 0;
}
