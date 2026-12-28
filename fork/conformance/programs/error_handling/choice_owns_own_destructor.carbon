// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   -1
//   -1000
//   -2
//   -3
//   -4
//   -5
//   -6
//   -6
//
// A choice with an out-of-line destructor (docs/design/sum_types.md) runs it once
// for each object: at the end of the scope, for the old value of an assignment, at
// a `break` and a `return`, and for a copy. It prints -n, or -1000 for `Empty`.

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
fn Scope() { var unused item: Item = Item.Full(1); }
fn ScopeEmpty() { var unused item: Item = Item.Empty; }
fn Assign() { var item: Item = Item.Full(2); item = Item.Full(3); }
fn Leave() {
  var unused outer: Item = Item.Full(5);
  while (true) {
    var unused inner: Item = Item.Full(4);
    if (true) { break; }
  }
  return;
}
fn Copy() { var item: Item = Item.Full(6); var unused copy: Item = item; }
fn Run() { Scope(); ScopeEmpty(); Assign(); Leave(); Copy(); }
