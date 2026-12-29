// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: OUTPUT-MISMATCH clearing a choice and leaving its full arm both skip the enum's destructor
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   9
//   7
//   11
//
// Clearing the arm must destroy its field before the next statement.
// Leaving Full active destroys the second field at scope exit.

import Core library "io";
import Cpp inline '''c++
enum class Tag : int { First = 3, Second = 7 };
''';

impl Cpp.Tag as Core.DestroyImpl {
  fn Op(ref self) { Core.Print(self as i32); }
}

choice Slot(T: Core.Copy & Core.Destroy) { Empty, Full(value: T) }
alias Owner = Slot(Cpp.Tag);

fn Hold() {
  var slot: Owner = Owner.Full(Cpp.Tag.First);
  slot = Owner.Empty;
  Core.Print(9);
  slot = Owner.Full(Cpp.Tag.Second);
}

fn Run() {
  Hold();
  Core.Print(11);
}
