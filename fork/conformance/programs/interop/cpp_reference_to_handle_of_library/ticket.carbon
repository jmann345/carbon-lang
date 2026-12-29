// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "ticket";

// Other files can only use pointers and references to a ticket.
class Ticket;

fn Issue() -> Ticket*;
fn Price(t: Ticket*) -> i32;
