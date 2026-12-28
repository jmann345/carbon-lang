// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "order";

class Ticket { var n: i32; }

fn Bump(ref t: Ticket) -> i32 {
  t.n += 5;
  return t.n;
}

fn Encode(var before: i32, after: i32, delta: i32) -> i32 {
  before += delta;
  return 100 * before + after;
}

fn Read(template N: i32, ref t: Ticket) -> i32 {
  return Encode(t.n, Bump(ref t), N);
}

fn First(ref t: Ticket) -> i32 { return Read(1, ref t); }
fn Second(ref t: Ticket) -> i32 { return Read(2, ref t); }
