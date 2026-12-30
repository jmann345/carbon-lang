// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//   8
//
// This class has no fields, but it is not an aggregate. The native factory
// runs the constructor once per element, and the array retains its stride.

import Core library "io";
import Cpp inline '''c++
inline int made = 0;
struct alignas(8) Built {
  Built() { ++made; }
};
static_assert(!__is_aggregate(Built) && sizeof(Built) == 8);
inline Built Make() { return Built(); }
inline int Count() { return made; }
using Addr = __UINTPTR_TYPE__;
inline int Gap(const void* _Nonnull a, const void* _Nonnull b) {
  return static_cast<int>(reinterpret_cast<Addr>(b) - reinterpret_cast<Addr>(a));
}
''';

fn Run() {
  var built: array(Cpp.Built, 2) = (Cpp.Make(), Cpp.Make());
  Core.Print(Cpp.Count());
  Core.Print(Cpp.Gap(&built[0], &built[1]));
}
