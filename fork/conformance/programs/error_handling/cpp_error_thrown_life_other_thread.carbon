// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   caught on another thread 9
//
// Carbon catches two exceptions on one thread and returns the first one. C++
// rethrows it on a second thread, after the first one ended.

import Core library "io";
import Cpp;

fn Catch(id: i32) -> Core.Result(i32, Cpp.Exception);

inline Cpp #'''c++
#include <carbon/expected.h>
#include <cstdio>
#include <optional>
#include <string>
#include <thread>
struct Tagged {
  std::string text;
  int id;
};
inline int Raise(int id) { throw Tagged{std::string(100, 'a'), id}; }
inline void Test() {
  std::optional<Carbon::expected<int, Carbon::Exception>> r;
  std::thread first([&] { r.emplace(Carbon::Catch(9)); });
  first.join();
  std::thread second([&] {
    if (r->has_value()) return;
    try { r->error().rethrow(); }
    catch (const Tagged& e) {
      if (e.text == std::string(100, 'a')) {
        std::printf("caught on another thread %d\n", e.id);
      }
    }
  });
  second.join();
}
'''#;

fn Get(id: i32) -> Core.Result(i32, Cpp.Exception) {
  return Core.Result(i32, Cpp.Exception).Success(Cpp.Raise(id)?);
}
fn Catch(id: i32) -> Core.Result(i32, Cpp.Exception) {
  var first: Core.Result(i32, Cpp.Exception) = Get(id);
  Get(id + 1);
  return first;
}

fn Run() -> i32 {
  Cpp.Test();
  return 0;
}
