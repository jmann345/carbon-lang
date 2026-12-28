// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// KNOWN-FAIL: OUTPUT-MISMATCH the temporaries of the scrutinee are destroyed before the arm runs
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1001
//   -1
//   1002
//   -2
//   1003
//   -3
//   1004
//   -4
//
// A temporary scrutinee lives until the end of the arm that binds its payload, in a
// `match`, an `if (let ...)`, a `let ... else` and as an element of a tuple. The arm
// prints 1000 + n, and the destructor -n.

import Core library "io";

choice Item { Full(n: i32), Empty }
impl Item as Core.DestroyImpl {
  fn Op(ref self) {
    match (self) {
      case .Full(n: i32) => { Core.Print(-n); }
      case .Empty => { Core.Print(-1000); }
    }
  }
}
fn Make(n: i32) -> Item { return Item.Full(n); }

fn Match() {
  match (Make(1)) { case .Full(n: i32) => { Core.Print(1000 + n); } case .Empty => {} }
}
fn If() { if (let .Full(n: i32) = Make(2)) { Core.Print(1000 + n); } }
fn Else() {
  let .Full(n: i32) = Make(3) else { return; }
  Core.Print(1000 + n);
}
fn Tuple() {
  match ((Make(4), 1004 as i32)) { case (_: Item, n: i32) => { Core.Print(n); } }
}
fn Run() { Match(); If(); Else(); Tuple(); }
