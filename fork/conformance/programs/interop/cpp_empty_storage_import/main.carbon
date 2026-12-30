// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   1
//   1
//
// The base comes directly from labels. The same type arrives through
// the second alternative of Slot. Both files with C++ must agree about
// its identity. Only an unrelated base can share the union's address.

import Core library "io";
import library "slots";
import library "labels";
import Cpp;

base class Other {}
class Repeated { extend base: Label; var slot: Slot; }
class Shared { extend base: Other; var slot: Slot; }

inline Cpp '''c++
static_assert(__is_same(decltype(Carbon::Slot::label), Carbon::Label));

inline int CheckRepeated(const Carbon::Repeated* p, const Carbon::Label* base,
                         const Carbon::Label* member) {
  return sizeof(*p) == 2 && base == static_cast<const Carbon::Label*>(p) &&
         member == &p->slot.label && base != member;
}
inline int CheckShared(const Carbon::Shared* p, const Carbon::Other* base,
                       const Carbon::Label* member) {
  return sizeof(*p) == 1 && base == static_cast<const Carbon::Other*>(p) &&
         member == &p->slot.label &&
         static_cast<const void*>(base) == static_cast<const void*>(member);
}
''';

fn Run() {
  var a: Repeated = {.base = {}, .slot = {.label = {}}};
  var b: Shared = {.base = {}, .slot = {.label = {}}};
  Core.Print(CheckLabels(&a.base, LabelOf(&a.slot)));
  Core.Print(Cpp.CheckRepeated(&a, &a.base, &a.slot.label));
  Core.Print(Cpp.CheckShared(&b, &b.base, LabelOf(&b.slot)));
}
