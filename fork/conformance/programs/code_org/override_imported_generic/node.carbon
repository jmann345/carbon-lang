// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "node";

class Input { var value: i32; }
class Output { var value: i32; }
impl Input as Core.ImplicitAs(Output) {
  fn Convert(self) -> Output { return {.value = self.value + 1}; }
}
impl Output as Core.ImplicitAs(Input) {
  fn Convert(self) -> Input { return {.value = self.value + 10}; }
}

base class Node(T: type) {
  var id: i32;
  virtual fn Id(self) -> i32 { return self.id; }
  virtual fn Map(unused self, input: Input) -> Output { return input; }
  virtual fn Kind(unused self) -> i32 { return 1; }
}

base class Leaf(T: type) {
  extend base: Node(T);
  // This isn't the signature of `Node.Map`, so the vtable has a thunk.
  override fn Map(unused self, input: Output) -> Input {
    return {.value = input.value};
  }
}

fn IdOf(node: Node(i32)*) -> i32 { return node->Id(); }
fn MapOf(node: Node(i32)*, value: i32) -> i32 {
  let output: Output = node->Map({.value = value});
  return output.value;
}
fn KindOf(node: Node(i32)*) -> i32 { return node->Kind(); }
