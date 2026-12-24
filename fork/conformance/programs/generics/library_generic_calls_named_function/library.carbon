// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "library";

class Param { var n: i32; }

class Result {
  fn Get(p: Param) -> i32;
}

fn CallGet[T: type](unused x: T) -> i32 {
  let p: Param = {.n = 5};
  return Result.Get(p);
}
