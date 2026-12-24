// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// KNOWN-FAIL: OUTPUT-MISMATCH C++ finds a function in the namespace of an argument for a name that Carbon declares for something that C++ can't have
// COMPILE-ARGS: --clang-arg=-std=c++20
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   0
//
// `Size` is a value in Carbon, so C++ code in the namespace `Carbon` can't call
// it. C++ must not take another `Size` for it, as it doesn't if `Size` is a
// `const int` in C++.

import Core library "io";
import Cpp;

let Size: i32 = 5;

inline Cpp '''c++
namespace other {
struct Value {};
int Size(Value) { return 7; }
}
namespace Carbon {
template <typename T>
int Call(T x) {
  if constexpr (requires { Size(x); }) { return Size(x); }
  return 0;
}
}
int CallSize() { return Carbon::Call(other::Value()); }
''';

fn Run() -> i32 {
  Core.Print(Cpp.CallSize());
  return 0;
}
