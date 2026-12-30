// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: OUTPUT-MISMATCH a class with a copy constructor from Carbon is trivially copyable for C++ until C++ uses a constructor of it
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   0
//   0
//
// A class with a copy constructor that isn't trivial is not trivially copyable in
// C++, wherever C++ asks.

import Core library "io";
import Cpp;

class Counted {
  var n: i32;
  fn Counted(ref other: Self) -> Self {
    other.n += 1;
    return {.n = other.n * 10};
  }
}

inline Cpp '''c++
inline constexpr bool before = __is_trivially_copyable(Carbon::Counted);
inline int Copy(Carbon::Counted& counted) {
  return Carbon::Counted(counted).n;
}
inline constexpr bool after = __is_trivially_copyable(Carbon::Counted);
inline int Before() { return before; }
inline int After() { return after; }
''';

fn Run() {
  Core.Print(Cpp.Before());
  Core.Print(Cpp.After());
}
