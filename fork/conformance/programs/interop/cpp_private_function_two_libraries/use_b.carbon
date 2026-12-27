// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "use_b";

import Cpp;
import library "b";
import library "pair";

inline Cpp '''c++
template <auto Function> inline int CallIt() { return Function(); }

inline int CallFB() { return Carbon::F_b(); }
inline int CallSumB() {
  Carbon::Pair pair;
  pair.x = 10;
  pair.y = 20;
  return Carbon::Sum_b(pair);
}
inline int CallGenericB() { return Carbon::Generic_b(1); }
inline int CallTemplateB() { return CallIt<Carbon::F_b>(); }
''';

fn CallAllB() -> i32 {
  return Cpp.CallFB() + Cpp.CallSumB() * 10 + Cpp.CallGenericB() * 1000 +
         Cpp.CallTemplateB() * 10000;
}
