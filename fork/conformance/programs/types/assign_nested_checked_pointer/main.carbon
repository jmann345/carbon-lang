// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   109
//   0
//   1
//   110
//   1
//   2
//   3
//
// The imported generic receives a pointer to the slot. Each Write starts
// a fresh lifetime with Copy. Only SelfDestruct ends that lifetime, and
// the source is destroyed when Exercise returns.

import Core library "io";
import Storage library "write";

var destroyed: i32 = 0;

class Ticket {
  adapt Core.MaybeUnformed(i32);
  impl as Core.UnformedInit {}
  impl as Core.Copy {
    fn Op(self) -> Self {
      returned var result: Self;
      result unsafe as i32 = 100 + (self unsafe as i32);
      return var;
    }
  }
  impl as Core.AssignWith(Self) {
    fn Op(ref self, src: Self) {
      self unsafe as i32 = 200 + (src unsafe as i32);
    }
  }
  impl as Core.DestroyImpl {
    fn Op(ref self) { destroyed += 1; }
  }
}

fn Exercise() {
  var src: Ticket;
  src unsafe as i32 = 9;
  var slot: Core.MaybeUnformed(Ticket);
  Storage.Write(&slot, src);
  Core.Print((slot unsafe as Ticket) unsafe as i32);
  Core.Print(destroyed);
  Core.SelfDestruct(ref (slot unsafe as Ticket));
  Core.Print(destroyed);

  src unsafe as i32 = 10;
  Storage.Write(&slot, src);
  Core.Print((slot unsafe as Ticket) unsafe as i32);
  Core.Print(destroyed);
  Core.SelfDestruct(ref (slot unsafe as Ticket));
  Core.Print(destroyed);
}

fn Run() -> i32 {
  Exercise();
  Core.Print(destroyed);
  return 0;
}
