// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   runtime_error bad input
//   out_of_range index 9
//   bad_alloc
//   out_of_range vector
//   nested outer
//   nested inner
//
// A standard exception keeps its dynamic type and its data on the way through
// Carbon: C++ rethrows what Carbon caught (error_handling.md, "Cpp.Exception").

import Core library "io";
import Cpp;
fn Catch(kind: i32) -> Core.Result(i32, Cpp.Exception);
inline Cpp #'''c++
#include <carbon/expected.h>
#include <cstdio>
#include <stdexcept>
#include <vector>
inline int Raise(int kind) {
  switch (kind) {
    case 0: throw std::runtime_error("bad input");
    case 1: throw std::out_of_range("index 9");
    case 2: throw std::bad_alloc();
    case 3: return std::vector<int>().at(1);
    case 4:
      try { throw std::logic_error("inner"); }
      catch (...) { std::throw_with_nested(std::runtime_error("outer")); }
  }
  return kind;
}
inline void Show(int kind) {
  auto r = Carbon::Catch(kind);
  if (r) return;
  try { r.error().rethrow(); }
  catch (const std::out_of_range& e) { std::printf("out_of_range %s\n", kind == 1 ? e.what() : "vector"); }
  catch (const std::bad_alloc&) { std::puts("bad_alloc"); }
  catch (const std::nested_exception& e) {
    std::printf("nested %s\n", dynamic_cast<const std::runtime_error&>(e).what());
    try { e.rethrow_nested(); }
    catch (const std::logic_error& inner) { std::printf("nested %s\n", inner.what()); }
  }
  catch (const std::runtime_error& e) { std::printf("runtime_error %s\n", e.what()); }
}
inline void ShowAll() { for (int kind = 0; kind != 5; ++kind) Show(kind); }
'''#;

fn Catch(kind: i32) -> Core.Result(i32, Cpp.Exception) {
  return Core.Result(i32, Cpp.Exception).Success(Cpp.Raise(kind)?);
}
fn Run() -> i32 {
  Cpp.ShowAll();
  return 0;
}
