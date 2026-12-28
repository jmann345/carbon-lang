// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "tickets";

var drops: i32 = 0;
var last: i32 = 0;

class Ticket {
  var id: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) {
      last = self.id;
      drops += 1;
    }
  }
}

fn Make(n: i32) -> Ticket { return {.id = n}; }
fn Last() -> i32 { return last; }
fn Count() -> i32 { return drops; }
fn Direct(n: i32) -> i32;
fn Indirect(n: i32) -> i32;
