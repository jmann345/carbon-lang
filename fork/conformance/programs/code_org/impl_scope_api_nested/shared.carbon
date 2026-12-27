// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "shared";

private class Group {
  class W { fn G(x: i32) -> i32; }
}

fn FromApi(x: i32) -> i32 { return Group.W.G(x); }
fn FromSibling(x: i32) -> i32;
