// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

impl library "a";

import Cpp inline '''c++
template <typename C>
int IsNegative(long (C::*_Nonnull method)() const, const C& object) {
  return (object.*method)() < 0;
}
''';

private class W {
  adapt i32;
  fn Get(self) -> i64;
}
impl W as Core.Copy {
  fn Op(self) -> Self = "primitive_copy";
}
fn W.Get(self) -> i64 = "int.convert";

fn First() -> i32 {
  let w: W = (-1 as i32) as W;
  return Cpp.IsNegative(W.Get, w);
}
