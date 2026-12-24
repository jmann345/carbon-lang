// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "top";

import library "mid";

class Top { var mid: Mid; }

fn Make(n: i32) -> Top {
  return {.mid = {.deep = {.t = 1, .inner = {.k = n}}}};
}
