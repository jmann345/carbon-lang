// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "use_a";

import Cpp;
import library "a";
import library "pair";

inline Cpp '''c++
template <auto Function> inline int CallIt() { return Function(); }

inline int CallFA() { return Carbon::F_a(); }
inline int CallSumA() {
  Carbon::Pair pair;
  pair.x = 10;
  pair.y = 20;
  return Carbon::Sum_a(pair);
}
inline int CallGenericA() { return Carbon::Generic_a(1); }
inline int CallTemplateA() { return CallIt<Carbon::F_a>(); }
''';

fn CallAllA() -> i32 {
  return Cpp.CallFA() + Cpp.CallSumA() * 10 + Cpp.CallGenericA() * 1000 +
         Cpp.CallTemplateA() * 10000;
}
