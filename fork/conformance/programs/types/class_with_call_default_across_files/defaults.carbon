// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "defaults";

fn Seven() -> i32 { return 7; }

class Holder {
  var a: i32;
  var b: i32 = Seven();
}
