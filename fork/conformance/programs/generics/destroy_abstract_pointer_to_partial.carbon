// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// KNOWN-FAIL: COMPILE-FAIL looking for the destructor of an abstract class with a pointer to its own `partial` type repeats the lookup for this type
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//
// `partial Node` can be destroyed: only an abstract type that isn't `partial`
// can't be (docs/design/values.md, "Core.SubobjectDestroy").

import Core library "io";

class Owner {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(self.id); } }
}

abstract class Node {
  var prev: Core.Optional((partial Node)*);
  var owner: Owner;
  fn Make(id: i32) -> partial Self {
    return {.prev = Core.Optional((partial Node)*).None(), .owner = {.id = id}};
  }
}

fn Take[T: Core.Destroy](var unused x: T) {}

fn Run() { Take(Node.Make(7)); }
