// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   16
//
// An unnamed zero-width bit-field separates fields without adding an
// element to initialize. A named empty struct and a literal both work
// in the returned array, whose stride comes from the C++ object.

import Core library "io";
import Cpp inline '''c++
struct alignas(16) Marker {
  unsigned : 0;
  unsigned : 0;
};
static_assert(sizeof(Marker) == 16 && __is_aggregate(Marker));
using Addr = __UINTPTR_TYPE__;
inline int Gap(const void* _Nonnull a, const void* _Nonnull b) {
  return static_cast<int>(reinterpret_cast<Addr>(b) - reinterpret_cast<Addr>(a));
}
''';

fn Markers() -> array(Cpp.Marker, 2) {
  let blank: {} = {};
  return (blank, {});
}

fn Run() {
  var marks: array(Cpp.Marker, 2) = Markers();
  Core.Print(Cpp.Gap(&marks[0], &marks[1]));
}
