// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// KNOWN-FAIL: OUTPUT-MISMATCH clearing a choice in a checked generic skips destruction of the class in its previous arm
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   103
//   -4
//   1
//   103
//   -4
//   2
//   103
//   -4
//   3
//   -3
//
// Each assignment of Empty ends the old Ticket. The matching tag after
// the assignment distinguishes a lost destructor from a missed update.

import Core library "io";

class Ticket {
  var id: i32;
  impl as Core.Copy {
    fn Op(self) -> Self {
      Core.Print(100 + self.id);
      return {.id = self.id + 1};
    }
  }
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-self.id); }
  }
}

choice Slot(T: Core.Copy & Core.Destroy) { Full(value: T), Empty }
alias Owner = Slot(Ticket);

fn Replace[T: Core.Copy & Core.Destroy](ref dst: T, src: T) { dst = src; }

fn Clear[T: Core.Copy & Core.Destroy](ref dst: Slot(T)) {
  dst = Slot(T).Empty;
}

fn After(s: Owner, mark: i32) -> i32 {
  match (s) {
    case .Full(_: Ticket) => { return 0; }
    case .Empty => { return mark; }
  }
}

fn Run() {
  var source: Ticket = {.id = 3};
  var a: Owner = Owner.Full(source);
  a = Owner.Empty;
  Core.Print(After(a, 1));
  var b: Owner = Owner.Full(source);
  Replace(ref b, Owner.Empty);
  Core.Print(After(b, 2));
  var c: Owner = Owner.Full(source);
  Clear(ref c);
  Core.Print(After(c, 3));
}
