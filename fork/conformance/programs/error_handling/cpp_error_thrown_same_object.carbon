// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   id 1 same 1
//   id 11 same 1
//
// The copy constructor of the thrown class throws, so nobody can copy the object.
// C++ changes it and throws it again with throw; or std::rethrow_exception. Carbon
// copies its handle, and C++ gets the same object from there.

import Core library "io";
import Cpp;

fn Catch(kind: i32) -> Core.Result(i32, Cpp.Exception);
inline Cpp #'''c++
#include <carbon/expected.h>
#include <cstdio>
#include <stdexcept>
struct Fragile {
  int id;
  explicit Fragile(int i) : id(i) {}
  Fragile(const Fragile&) { throw std::runtime_error("copy failed"); }
};
inline const Fragile* object = nullptr;
inline int Raise(int kind) {
  try {
    throw Fragile(kind);
  } catch (Fragile& e) {
    object = &e;
    ++e.id;
    if (kind == 10) std::rethrow_exception(std::current_exception());
    throw;
  }
}
inline void Show(int kind) {
  auto r = Carbon::Catch(kind);
  if (r) return;
  try { r.error().rethrow(); }
  catch (const Fragile& e) { std::printf("id %d same %d\n", e.id, &e == object); }
}
'''#;

fn Get(kind: i32) -> Core.Result(i32, Cpp.Exception) {
  return Core.Result(i32, Cpp.Exception).Success(Cpp.Raise(kind)?);
}
fn Catch(kind: i32) -> Core.Result(i32, Cpp.Exception) {
  var r: Core.Result(i32, Cpp.Exception) = Get(kind);
  var copy: Core.Result(i32, Cpp.Exception) = r;
  return copy;
}
fn Run() -> i32 {
  Cpp.Show(0);
  Cpp.Show(10);
  return 0;
}
