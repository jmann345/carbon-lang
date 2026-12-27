// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "b";

import library "a";

fn CallMake[T: type](unused x: T, n: i32) -> i32 {
  let p: Param = {.n = n};
  var r: Result = Maker.Make(p);
  return r.a + r.b + r.c;
}
