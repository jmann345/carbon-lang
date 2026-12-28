// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// KNOWN-FAIL: OUTPUT-MISMATCH a choice copies the bytes of an adapter of a pointer and never destroys it, also if it comes from another library
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//   3
//   2
//   0
//
// A choice of another library, and a generic choice of it that this file uses
// with an adapter of it, own the adapter. The numbers count the owners.

import Core library "io";
import library "owner";

fn Test(live: i32*) {
  var owner: Owner = Own(live);
  var a: Item = Item.Full(owner); Core.Print(*live);
  var unused b: Maybe(Owner) = Maybe(Owner).Some(owner); Core.Print(*live);
  a = Item.Empty; Core.Print(*live);
}
fn Run() { var live: i32 = 0; Test(&live); Core.Print(live); }
