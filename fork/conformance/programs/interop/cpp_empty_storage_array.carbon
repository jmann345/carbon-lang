// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: OUTPUT-MISMATCH Carbon assigns all three elements of an empty class the same address
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   3
//
// Carbon allocates the array and computes all three addresses. C++ checks
// that each step covers one whole, nonempty object of the exported type.

import Core library "io";
import Cpp inline '''c++
#include <cstdint>
''';

var drops: i32 = 0;
class E {
  impl as Core.DestroyImpl {
    fn Op(unused ref self) { drops += 1; }
  }
}

inline Cpp '''c++
inline int Stride(const Carbon::E* a, const Carbon::E* b, const Carbon::E* c) {
  auto x = reinterpret_cast<std::uintptr_t>(a);
  auto y = reinterpret_cast<std::uintptr_t>(b);
  auto z = reinterpret_cast<std::uintptr_t>(c);
  return x < y && y < z && y - x == sizeof(Carbon::E) &&
         z - y == sizeof(Carbon::E);
}
''';

fn Use() {
  var a: array(E, 3) = ({}, {}, {});
  Core.Print(Cpp.Stride(&a[0], &a[1], &a[2]));
}

fn Run() {
  Use();
  Core.Print(drops);
}
