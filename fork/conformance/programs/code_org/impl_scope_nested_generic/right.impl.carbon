// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

impl library "groups";

private class Group {
  class W(T: type) {
    fn G(x: i32) -> i32 { return x - 3; }
  }
}

fn Right(x: i32) -> i32 {
  return Group.W(bool).G(Group.W(i32).G(x));
}
