// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "library";

import library "impls";
import Cpp inline '''c++
#include <type_traits>
// One digit for each class, 1 if C++ has to destroy its objects.
template <typename... Classes>
constexpr int NeedDestructionInLibrary() {
  int digits = 0;
  ((digits = digits * 10 + !std::is_trivially_destructible_v<Classes>), ...);
  return digits;
}
''';

// An `impl` destroys a field of these.
class HasInClass { var in_class: InClass; }
class HasAfterClass { var after_class: AfterClass; }
class HasSpecific { var cell: Cell(Mark); }
class HasGeneric { var t: Generic(i32); var n: i32; }

// None destroys these.
class Scalars { var n: i32; var p: Scalars*; var a: array(i32, 2); }
class HasOtherSpecific { var cell: Cell(i32); }
class HasBox { var box: Box(i32); var n: i32; }

fn MakeHasGeneric(n: i32) -> HasGeneric { return {.t = {.t = n}, .n = n}; }

// This finds the `impl` of the prelude that does nothing.
fn DestroyInLibrary() -> i32 {
  var has_box: HasBox = {.box = {.t = 1}, .n = 2};
  return has_box.n;
}

inline Cpp '''c++
int AskInLibrary() {
  constexpr int answer = NeedDestructionInLibrary<
      Carbon::HasInClass, Carbon::HasAfterClass, Carbon::HasSpecific,
      Carbon::HasGeneric, Carbon::Scalars, Carbon::HasOtherSpecific,
      Carbon::HasBox>();
  return answer;
}
int Multiply(Carbon::HasBox box) { return box.box.t * box.n; }
''';
