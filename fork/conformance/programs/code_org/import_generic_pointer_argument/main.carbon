// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Importing
// KNOWN-FAIL: COMPILE-FAIL importing the alias reaches an unhandled AddrOf
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   0
//   0
//   10
//   0
//   10
//   18
//
// Snapshot returns Holder(Original). Rebuilding the address in another
// library must give the same type. The two variables start with the same
// value, but a change to one must only be seen by its own holder.

import Core library "io";
import library "owner";
import library "relay";

fn Run() {
  var first: Holder(Again) = Snapshot();
  var second: Holder(OtherAddress) = {.initial = other};
  Core.Print(first.Change());
  Core.Print(second.Change());

  *Original = 23;
  Core.Print(first.Change());
  Core.Print(second.Change());

  other = 31;
  Core.Print(first.Change());
  Core.Print(second.Change());
}
