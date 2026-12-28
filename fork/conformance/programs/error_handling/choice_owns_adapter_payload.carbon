// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// KNOWN-FAIL: OUTPUT-MISMATCH a choice copies the bytes of an adapter of a pointer and never destroys it, although the adapter has a `Core.Copy` and a destructor
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//   3
//   2
//   3
//   2
//   1
//   0
//
// An adapter with its own `Core.Copy` and destructor is copied and destroyed by
// them as a payload, also inside a tuple. The numbers count the owners: the
// variable of `Test` and one for each choice that holds a copy.

import Core library "io";

fn Same(p: i32*) -> i32* { return p; }
class Owner {
  adapt i32*;
  impl as Core.Copy {
    fn Op(self) -> Self { ++*(self as i32*); return Same(self as i32*) as Self; }
  }
  impl as Core.DestroyImpl { fn Op(ref self) { --*(self as i32*); } }
}
fn Own(live: i32*) -> Owner { ++*live; return Same(live) as Owner; }
choice Item { Full(owner: Owner), Tuple(t: (Owner, i32)), Number(n: i64), Empty }
fn Tuple(owner: Owner) -> Item { var t: (Owner, i32) = (owner, 1); return Item.Tuple(t); }
fn Test(live: i32*) {
  var owner: Owner = Own(live);
  var a: Item = Item.Full(owner); Core.Print(*live);
  var b: Item = a; Core.Print(*live);
  a = Item.Number(1); Core.Print(*live);
  a = Tuple(owner); Core.Print(*live);
  a = Item.Empty; Core.Print(*live);
  b = a; Core.Print(*live);
}
fn Run() { var live: i32 = 0; Test(&live); Core.Print(live); }
