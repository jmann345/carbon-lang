// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes when C++ code in an `import Cpp inline` needs an `impl` of a library that names a C++ class
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//
// C++ code in an `import Cpp inline` asks whether a class of another library has
// an operator. The answer is in an `impl` with a C++ class of that library. The
// same code in an `inline Cpp` works.

import Core library "io";
import Cpp inline '''c++
struct Item;
template <class T> auto Ask(T* _Nonnull t, int) -> decltype(*t + static_cast<Item*>(nullptr), 0) { return 2; }
template <class T> int Ask(T* _Nonnull, long) { return 1; }
inline int AskSum() {
  return Ask<Carbon::Sum>(reinterpret_cast<Carbon::Sum*>(8), 0);
}
''';
import library "sum";

fn Run() -> i32 {
  Core.Print(Cpp.AskSum());
  return 0;
}
