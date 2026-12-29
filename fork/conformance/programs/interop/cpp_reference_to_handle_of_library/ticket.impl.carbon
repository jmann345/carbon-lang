// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

impl library "ticket";

class Ticket { var price: i32; }

var ticket: Ticket = {.price = 20};

fn Issue() -> Ticket* { return &ticket; }
fn Price(t: Ticket*) -> i32 { return t->price; }
