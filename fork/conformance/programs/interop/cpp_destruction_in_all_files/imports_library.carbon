// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "imports_library";

import Core library "io";
// This is the only way to the impls.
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
      Carbon::HasInClass, Carbon::HasAfterClass, Carbon::HasSpecific,
      Carbon::HasGeneric, Carbon::Scalars, Carbon::HasOtherSpecific,
      Carbon::HasBox>();
  return answer;
}
int Get(const Carbon::HasGeneric& has_generic) { return has_generic.n; }
''';

fn ReadAndDestroy() {
  var has_generic: HasGeneric = MakeHasGeneric(5);
  Core.Print(Cpp.Get(has_generic));
}
