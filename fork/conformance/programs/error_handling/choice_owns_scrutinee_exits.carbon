// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1001
//   -1
//   2002
//   -2
//   1003
//   -3
//   -4
//   9
//   -5
//   1006
//   -6
//   2007
//   -7
//   8
//   -8
//   1001
//   -1
//   1002
//   -2
//   -3
//   1001
//   -1
//   -2
//   7
//   -9
//   10
//   -10
//
// A temporary scrutinee is destroyed exactly once on each way out of the
// statement: the end of an arm, a failed guard, an `else`, `return`, `break`,
// `continue` and the end of each iteration of a `while (let ...)`. An `if (let
// ...)` destroys it before its `else` block.

import Core library "io";

choice Item { Full(n: i32), Other(n: i32) }
impl Item as Core.DestroyImpl {
  fn Op(ref self) {
    match (self) {
      case .Full(n: i32) => { Core.Print(-n); }
      case .Other(n: i32) => { Core.Print(-n); }
    }
  }
}
fn Full(n: i32) -> Item { return Item.Full(n); }
fn Other(n: i32) -> Item { return Item.Other(n); }

fn Guard(var item_number: i32, limit: i32) {
  match (Full(item_number)) {
    case .Full(n: i32) if (n < limit) => { Core.Print(1000 + n); }
    case .Full(n: i32) => { Core.Print(2000 + n); }
    default => {}
  }
}
fn Return(n: i32) -> i32 {
  match (Full(n)) {
    case .Full(m: i32) => { Core.Print(1000 + m); return m; }
    default => { return 0; }
  }
}
fn IfElse(n: i32) {
  if (let .Full(_: i32) = Other(n)) {
    Core.Print(0);
  } else {
    Core.Print(9);
  }
}
fn ElseReturn(n: i32) {
  let .Full(_: i32) = Other(n) else { return; }
  Core.Print(0);
}
fn Default(n: i32) {
  match (Other(n)) {
    case .Full(_: i32) => { Core.Print(0); }
    default => { Core.Print(2000 + n); }
  }
}
fn IfReturn(n: i32) -> i32 {
  if (let .Full(m: i32) = Full(n)) { Core.Print(m); return m; }
  return 0;
}
fn Next(p: i32*, last: i32) -> Item {
  *p += 1;
  if (*p == last) { return Other(*p); }
  return Full(*p);
}
fn While() {
  var i: i32 = 0;
  while (let .Full(n: i32) = Next(&i, 3)) { Core.Print(1000 + n); }
}
fn ContinueBreak() {
  var i: i32 = 0;
  while (let .Full(n: i32) = Next(&i, 9)) {
    if (n == 2) { break; }
    Core.Print(1000 + n);
    continue;
  }
  Core.Print(7);
}
fn BreakMatch() {
  while (true) {
    match (Full(9)) { case .Full(_: i32) => { break; } default => {} }
  }
}
fn VarElse() {
  var .Full(n: i32) = Full(10) else { return; }
  n += 0;
  Core.Print(n);
}
fn Run() {
  Guard(1, 2);
  Guard(2, 2);
  Return(3);
  IfElse(4);
  ElseReturn(5);
  if (true) { Return(6); }
  Default(7);
  IfReturn(8);
  While();
  ContinueBreak();
  BreakMatch();
  VarElse();
}
