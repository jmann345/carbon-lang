// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   1
//
// The active member is the second one. The Tag base cannot share an
// address with items[0], so the union starts at offset four. An unrelated
// base can share that address. Only the initialized arm is observed.

import Core library "io";
import Cpp inline '''c++
#include <cstdint>
''';

base class Tag {}
base class Other {}
union Slot { var n: i32; var items: array(Tag, 2); }
class Same { extend base: Tag; var slot: Slot; }
class Different { extend base: Other; var slot: Slot; }

inline Cpp '''c++
using T = Carbon::Tag;
inline int SameRoot(const Carbon::Same* p, const T* root, const T* a,
                    const T* b) {
  auto start = reinterpret_cast<std::uintptr_t>(p);
  return __is_union(Carbon::Slot) && sizeof(Carbon::Slot) == 4 &&
         sizeof(*p) == 8 && root == static_cast<const T*>(p) &&
         root != a && root != b && a == &p->slot.items[0] &&
         b == &p->slot.items[1] &&
         reinterpret_cast<std::uintptr_t>(a) == start + 4 &&
         reinterpret_cast<std::uintptr_t>(b) == start + 5;
}
inline int OtherRoot(const Carbon::Different* p, const T* a, const T* b) {
  auto start = reinterpret_cast<std::uintptr_t>(p);
  return sizeof(*p) == 4 && a == &p->slot.items[0] &&
         b == &p->slot.items[1] &&
         reinterpret_cast<std::uintptr_t>(a) == start &&
         reinterpret_cast<std::uintptr_t>(b) == start + 1;
}
''';

fn Run() {
  var x: Same = {.base = {}, .slot = {.items = ({}, {})}};
  var y: Different = {.base = {}, .slot = {.items = ({}, {})}};
  Core.Print(Cpp.SameRoot(&x, &x.base, &x.slot.items[0], &x.slot.items[1]));
  Core.Print(Cpp.OtherRoot(&y, &y.slot.items[0], &y.slot.items[1]));
}
