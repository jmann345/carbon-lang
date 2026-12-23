// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Single inheritance
// KNOWN-FAIL: COMPILE-FAIL a field that a function returns is lost in a literal of a derived class with a virtual function
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   35
//   -5
//
// A literal of a derived class is an argument. A function returns a field of its
// base part, so that field is initialized in place, in the temporary object that
// the parameter names (docs/design/classes.md, "Construction").

import Core library "io";

class Tag {
  var id: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-self.id); }
  }
}

fn MakeTag(id: i32) -> Tag { return {.id = id}; }

base class Node {
  var tag: Tag;
  virtual fn Size(self) -> i32 { return 1; }
}

class Leaf {
  extend base: Node;
  var size: i32;
  override fn Size(self) -> i32 { return self.size; }
}

fn Describe(leaf: Leaf) -> i32 { return leaf.Size() * 10 + leaf.tag.id; }

fn Run() -> i32 {
  Core.Print(Describe({.base = {.tag = MakeTag(5)}, .size = 3}));
  return 0;
}
