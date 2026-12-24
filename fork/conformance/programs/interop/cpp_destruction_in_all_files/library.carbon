// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "library";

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

class Box(T: type) { var t: T; }
class Cell(T: type) { var t: T; }
class Mark { var n: i32; }

// An `impl` destroys these.
class InClass {
  var n: i32;
  impl as Core.DestroyImpl { fn Op(ref unused self) {} }
}
class AfterClass { var n: i32; }
impl AfterClass as Core.DestroyImpl { fn Op(ref unused self) {} }
class HasInClass { var n: i32; var in_class: InClass; }
class HasSpecific { var cell: Cell(Mark); }
impl Cell(Mark) as Core.DestroyImpl { fn Op(ref unused self) {} }
class Generic(T: type) {
  var t: T;
  impl as Core.DestroyImpl { fn Op(ref unused self) {} }
}
class HasGeneric { var t: Generic(i32); }

// None destroys these.
class Scalars { var n: i32; var p: Scalars*; var a: array(i32, 2); }
class HasOtherSpecific { var cell: Cell(i32); }
class HasBox { var box: Box(i32); var n: i32; }

// This finds the `impl` of the prelude that does nothing.
fn DestroyInLibrary() -> i32 {
  var has_box: HasBox = {.box = {.t = 1}, .n = 2};
  return has_box.n;
}

inline Cpp '''c++
int AskInLibrary() {
  constexpr int answer = NeedDestruction<
      Carbon::InClass, Carbon::AfterClass, Carbon::HasInClass,
      Carbon::HasSpecific, Carbon::HasGeneric, Carbon::Scalars,
      Carbon::HasOtherSpecific, Carbon::HasBox>();
  return answer;
}
int Multiply(Carbon::HasBox box) { return box.box.t * box.n; }
''';
