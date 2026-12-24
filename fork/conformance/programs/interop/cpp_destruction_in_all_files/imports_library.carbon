// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "imports_library";

import library "library";
import Cpp inline '''c++
#include <type_traits>
// One digit for each class, 1 if C++ has to destroy its objects.
template <typename... Classes>
constexpr int NeedDestruction() {
  int digits = 0;
  ((digits = digits * 10 + !std::is_trivially_destructible_v<Classes>), ...);
  return digits;
}
''';

inline Cpp '''c++
int AskWithLibrary() {
  constexpr int answer = NeedDestruction<
      Carbon::InClass, Carbon::AfterClass, Carbon::HasInClass,
      Carbon::HasSpecific, Carbon::HasGeneric, Carbon::Scalars,
      Carbon::HasOtherSpecific, Carbon::HasBox>();
  return answer;
}
''';
