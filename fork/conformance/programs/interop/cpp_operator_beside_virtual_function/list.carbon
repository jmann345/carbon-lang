// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "list";

import library "shapes";

class List {
  var v: i32;
  var head: Node*;
}

impl List as Core.AddWith(List) where .Result = i32 {
  fn Op(self, other: List) -> i32 { return self.v + other.v; }
}
impl List as Core.AddWith(Shape) where .Result = i32 {
  fn Op(self, shape: Shape) -> i32 { return self.v + shape.v; }
}
impl List as Core.AddWith(i32) where .Result = Node* {
  fn Op(self, unused n: i32) -> Node* { return self.head; }
}
