// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "shapes";

interface HasArea {
  fn Area(self) -> i32;
}

class Square { var side: i32; }

// Defined in the impl file.
impl Square as HasArea;
