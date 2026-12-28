// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   make 1
//   rethrown 1
//   rethrown 1
//   still held
//   drop 1
//   end
// KNOWN-FAIL: OUTPUT-MISMATCH Carbon::Exception does not release the exception object, so C++ never destroys what Carbon returned
//
// Carbon returns a caught exception to C++. C++ rethrows it twice and still
// holds it. The object is destroyed once, when the C++ result is gone.

import Core library "io";
import Cpp;

fn Catch(kind: i32) -> Core.Result(i32, Cpp.Exception);

inline Cpp #'''c++
#include <carbon/expected.h>
#include <cstdio>
struct Tracked {
  explicit Tracked(int i) : id(i) { std::printf("make %d\n", id); }
  Tracked(const Tracked& other) : id(other.id) { std::printf("copy %d\n", id); }
  ~Tracked() { std::printf("drop %d\n", id); }
  int id;
};
inline int Raise(int id) { throw Tracked(id); }
inline void Test() {
  {
    auto r = Carbon::Catch(1);
    if (r) return;
    for (int i = 0; i < 2; ++i) {
      try { r.error().rethrow(); }
      catch (const Tracked& e) { std::printf("rethrown %d\n", e.id); }
    }
    std::puts("still held");
  }
  std::puts("end");
}
'''#;

fn Catch(kind: i32) -> Core.Result(i32, Cpp.Exception) {
  return Core.Result(i32, Cpp.Exception).Success(Cpp.Raise(kind)?);
}

fn Run() -> i32 {
  Cpp.Test();
  return 0;
}
