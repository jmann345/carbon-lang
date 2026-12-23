// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

impl library "shapes";

impl Square as HasArea {
  fn Area(self) -> i32 { return self.side * self.side; }
}
