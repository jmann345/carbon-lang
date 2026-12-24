// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// KNOWN-FAIL: OUTPUT-MISMATCH C++ calls the method of the base class where Carbon finds the name in an `extend impl` too and calls it ambiguous
// COMPILE-ARGS: --clang-arg=-std=c++20
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   0
//
// `both.Get()` is an error in Carbon, because the name is in the interface and in
// the base class. C++ must not pick one of them silently.

import Core library "io";
import Cpp;

interface HasGet {
  fn Get(self: Self) -> i32;
}

base class Base {
  fn Get(unused self: Self) -> i32 { return 1; }
}

class Both {
  extend base: Base;
  extend impl as HasGet {
    fn Get(unused self: Self) -> i32 { return 2; }
  }
  fn Make() -> Both { return {.base = {}}; }
}

inline Cpp '''c++
template <typename T>
int Get(const T& t) {
  if constexpr (requires { t.Get(); }) { return t.Get(); }
  return 0;
}
int GetBoth() { return Get(Carbon::Both::Make()); }
''';

fn Run() -> i32 {
  Core.Print(Cpp.GetBoth());
  return 0;
}
