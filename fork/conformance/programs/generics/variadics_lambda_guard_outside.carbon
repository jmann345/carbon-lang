// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Definition-checked variadics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   107
//   -7
//   200
//   2
//   -2
//   202
//   700
//   200
//   3
//   -3
//   203
//   9
//   109
//   -9
//   9
//
// The same three positions see success, skip, failure and then skip,
// failure, success. The guard owns the ticket through a successful arm.
// On failure the ticket dies before the fallback. Zero makes no ticket.
// The lambda is defined before the expansion. Moving the definition
// inside it in variadics_lambda_guard_inside keeps the same lifetimes.

import Core library "io";

class Ticket {
  var id: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-self.id); }
  }
}

fn Make(id: i32) -> Ticket {
  Core.Print(id);
  return {.id = id};
}

fn Above(ticket: Ticket, limit: i32) -> bool { return ticket.id > limit; }

fn Digits(... each n: i32) -> i32 {
  var digits: i32 = 0;
  ... digits = digits * 10 + each n;
  return digits;
}

fn Expand(... each x: i32) -> i32 {
  alias with_default = fn (id: i32, limit: i32 = 5) -> i32 {
    match (id) {
      default if ((id > 0) and Above(Make(id), limit)) => {
        Core.Print(100 + id);
        return id;
      }
      default => {
        Core.Print(200 + id);
        return 0;
      }
    }
    return -1;
  };
  return Digits(... with_default(each x));
}

fn Run() {
  Core.Print(Expand(7, 0, 2));
  Core.Print(Expand(0, 3, 9));
}
