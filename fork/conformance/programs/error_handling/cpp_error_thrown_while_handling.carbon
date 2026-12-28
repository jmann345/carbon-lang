// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   carbon caught 2
//   still handling 1
//   carbon caught 3
//   after unwinding 4
//   carbon caught 6
//
// Carbon catches an exception while C++ handles another one, and while C++
// unwinds for another one. The outer exception is not affected. Last, a handler
// throws a new exception in place of the one that it handles.

import Core library "io";
import Cpp;
fn Catch(kind: i32) -> Core.Result(i32, Cpp.Exception);

inline Cpp #'''c++
#include <carbon/expected.h>
#include <cstdio>
#include <exception>
struct Tagged { int id; };
inline int Raise(int id) {
  if (id != 5) throw Tagged{id};
  try { throw Tagged{id}; }
  catch (const Tagged& e) { throw Tagged{e.id + 1}; }
}
inline void Show(int id) {
  auto r = Carbon::Catch(id);
  if (r) return;
  try { r.error().rethrow(); }
  catch (const Tagged& e) { std::printf("carbon caught %d\n", e.id); }
}
struct Cleanup { ~Cleanup() { Show(3); } };
inline void Test() {
  try {
    throw Tagged{1};
  } catch (const Tagged&) {
    Show(2);
    try { throw; }
    catch (const Tagged& e) { std::printf("still handling %d\n", e.id); }
  }
  try { Cleanup cleanup; throw Tagged{4}; }
  catch (const Tagged& e) { std::printf("after unwinding %d\n", e.id); }
  Show(5);
}
'''#;

fn Catch(kind: i32) -> Core.Result(i32, Cpp.Exception) {
  return Core.Result(i32, Cpp.Exception).Success(Cpp.Raise(kind)?);
}

fn Run() -> i32 {
  Cpp.Test();
  return 0;
}
