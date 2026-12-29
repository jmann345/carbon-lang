// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

impl library "ticket";

class Ticket { var price: i32; }

var tickets: array(Ticket, 3) = ({.price = 0}, {.price = 0}, {.price = 0});
var issued: i32 = 0;

fn Issue(price: i32) -> Ticket* {
  let t: Ticket* = &tickets[issued];
  issued += 1;
  t->price = price;
  return t;
}
fn Price(t: Ticket*) -> i32 { return t->price; }
