// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: C++ interop — exporting Carbon templates/checked generics as C++ templates
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   1
//   1
//
// Mark(7) and Mark(8) start at the same address in Pair. The outer
// Mark(8) in Again must avoid the inner one even though Mark(7) is the
// first base encountered. Mark(9) has no conflict with either.

import Core library "io";
import Cpp inline '''c++
#include <cstdint>
''';

base class Mark(N: i32) {}
class Pair { extend base: Mark(7); var item: Mark(8); }
class Again { extend base: Mark(8); var pair: Pair; }
class Fresh { extend base: Mark(9); var pair: Pair; }

inline Cpp '''c++
using A = Carbon::Mark<7>;
using B = Carbon::Mark<8>;
using C = Carbon::Mark<9>;
inline int PairLayout(const Carbon::Pair* p, const A* a, const B* b) {
  return __is_empty(A) && __is_empty(B) && sizeof(*p) == 1 &&
         a == static_cast<const A*>(p) && b == &p->item &&
         static_cast<const void*>(a) == static_cast<const void*>(b);
}
inline int Repeated(const Carbon::Again* p, const B* root, const B* inner) {
  return sizeof(*p) == 2 && root == static_cast<const B*>(p) &&
         inner == &p->pair.item && root != inner &&
         reinterpret_cast<std::uintptr_t>(inner) ==
             reinterpret_cast<std::uintptr_t>(root) + 1;
}
inline int Distinct(const Carbon::Fresh* p, const C* root, const B* inner) {
  return sizeof(*p) == 1 && root == static_cast<const C*>(p) &&
         inner == &p->pair.item &&
         static_cast<const void*>(root) == static_cast<const void*>(inner);
}
''';

fn Run() {
  var x: Again = {.base = {}, .pair = {.base = {}, .item = {}}};
  var y: Fresh = {.base = {}, .pair = {.base = {}, .item = {}}};
  Core.Print(Cpp.PairLayout(&x.pair, &x.pair.base, &x.pair.item));
  Core.Print(Cpp.Repeated(&x, &x.base, &x.pair.item));
  Core.Print(Cpp.Distinct(&y, &y.base, &y.pair.item));
}
