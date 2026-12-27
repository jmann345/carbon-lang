// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "tags";

private class Left {
  class Tag { var value: i32; var spare: i32; }
}
private class Right {
  class Tag { var spare: i32; var value: i32; }
}

fn MakeLeft() -> Left.Tag { return {.value = 11, .spare = 98}; }
fn MakeRight() -> Right.Tag { return {.spare = 97, .value = 3}; }
