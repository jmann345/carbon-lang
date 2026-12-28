// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// KNOWN-FAIL: COMPILE-FAIL a call of a C++ function with an ellipsis and an argument for it crashes the compiler
// EXPECT-STDOUT:
//   6
//
// A C function with an ellipsis gets an argument for it. If the compiler does
// not support this, it has to say so. `?` on the call crashes in the same way.

import Core library "io";
import Cpp;

inline Cpp '''c++
inline int Sum(int n, ...) {
  __builtin_va_list list; __builtin_va_start(list, n);
  int m = __builtin_va_arg(list, int);
  __builtin_va_end(list);
  return n + m;
}
''';

fn Run() -> i32 {
  Core.Print(Cpp.Sum(1, 5 as i32));
  return 0;
}
