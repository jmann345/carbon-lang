// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   8
//   9
//   1009
//   1010
//   10
//
// A class with a pointer to itself can be destroyed as `partial`: no part of it
// can't be, and it didn't opt out (docs/design/values.md,
// "Core.SubobjectDestroy"). A generic function or class asks for that first.

import Core library "io";

class Owner {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(self.id); } }
}

base class Node {
  var next: Core.Optional(Node*);
  var owner: Owner;
  fn Make(id: i32) -> partial Self {
    return {.next = Core.Optional(Node*).None(), .owner = {.id = id}};
  }
}

base class List(T: type) {
  var next: Core.Optional(List(T)*);
  var owner: Owner;
  fn Make(id: i32) -> partial Self {
    return {.next = Core.Optional(List(T)*).None(), .owner = {.id = id}};
  }
}

// This one has a destructor, too.
base class Tree {
  var children: (Core.Optional(Tree*), Core.Optional(Tree*));
  var owner: Owner;
  fn Make(id: i32) -> partial Self {
    return {.children = (Core.Optional(Tree*).None(),
                         Core.Optional(Tree*).None()),
            .owner = {.id = id}};
  }
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(1000 + self.owner.id); }
  }
}

fn Take[T: Core.Destroy](var unused x: T) {}

class Box(T: Core.Destroy) { var value: T; }

fn InBox() {
  var unused box: Box(partial Node) = {.value = Node.Make(8)};
}

fn Run() {
  Take(Node.Make(7));
  InBox();
  Take(List(i32).Make(9));
  Core.Print(1009);
  Take(Tree.Make(10));
}
