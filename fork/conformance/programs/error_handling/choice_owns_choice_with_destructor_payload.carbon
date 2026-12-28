// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// KNOWN-FAIL: OUTPUT-MISMATCH a choice never destroys a payload that is a choice without payloads and with its own destructor
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   -7
//   -7
//
// A choice without payloads can be a payload, and it can have an out-of-line `impl`
// (docs/design/sum_types.md). A destructor in one runs once for the variable and
// once for the payload.

import Core library "io";

choice Flag { On, Off }
impl Flag as Core.DestroyImpl { fn Op(unused ref self) { Core.Print(-7); } }
choice Item { Full(flag: Flag), Empty }

fn Hold() {
  var flag: Flag = Flag.On;
  var unused item: Item = Item.Full(flag);
  Core.Print(1);
}
fn Run() { Hold(); }
