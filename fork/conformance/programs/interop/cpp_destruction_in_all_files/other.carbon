// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "other";

import library "impls";
import library "library";
import Cpp inline '''c++
#include <type_traits>
// One digit for each class, 1 if C++ has to destroy its objects.
template <typename... Classes>
constexpr int NeedDestructionInOther() {
  int digits = 0;
  ((digits = digits * 10 + !std::is_trivially_destructible_v<Classes>), ...);
  return digits;
}
''';

// Only a file that imports this library knows these. They are for another specific
// of `Box` than `HasBox` has, and for tuples.
class File { var n: i32; }
impl Box(File) as Core.DestroyImpl { fn Op(ref unused self) {} }
impl forall [T: type] (File, T) as Core.DestroyImpl {
  fn Op(ref unused self) {}
}

inline Cpp '''c++
int AskInOther() {
  constexpr int answer = NeedDestructionInOther<
      Carbon::HasInClass, Carbon::HasAfterClass, Carbon::HasSpecific,
      Carbon::HasGeneric, Carbon::Scalars, Carbon::HasOtherSpecific,
      Carbon::HasBox>();
  return answer;
}
''';
