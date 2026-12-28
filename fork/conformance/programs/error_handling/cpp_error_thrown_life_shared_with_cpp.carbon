// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   make 1
//   10
//   kept 1
//   drop 1
//   11
// KNOWN-FAIL: OUTPUT-MISMATCH Destroying a Cpp.Exception does not release the exception object, so it is never destroyed
//
// C++ keeps the same exception in a std::exception_ptr. Carbon drops its share,
// the object lives on, and C++ destroys it when it lets go of the last one.

import Core library "io";
import Cpp;
inline Cpp #'''c++
#include <cstdio>
#include <exception>
struct Tracked { int id;
  explicit Tracked(int i) : id(i) { std::printf("make %d\n", id); }
  Tracked(const Tracked& other) : id(other.id) { std::printf("copy %d\n", id); }
  ~Tracked() { std::printf("drop %d\n", id); }
};
inline std::exception_ptr kept;
inline int Raise(int id) {
  try { throw Tracked(id); }
  catch (...) {
    kept = std::current_exception();
    throw;
  }
}
inline void ShowKept() noexcept {
  try { std::rethrow_exception(kept); }
  catch (const Tracked& e) { std::printf("kept %d\n", e.id); }
}
inline void Forget() noexcept { kept = nullptr; }
'''#;

fn Get(id: i32) -> Core.Result(i32, Cpp.Exception) {
  return Core.Result(i32, Cpp.Exception).Success(Cpp.Raise(id)?);
}
fn Look() {
  match (Get(1)) {
    case .Success(v: i32) => { Core.Print(v); }
    case .Failure(e: Cpp.Exception) => { e; Core.Print(10); }
  }
}

fn Run() -> i32 {
  Look();
  Cpp.ShowKept();
  Cpp.Forget();
  Core.Print(11);
  return 0;
}
