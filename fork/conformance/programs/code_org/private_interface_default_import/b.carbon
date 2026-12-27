// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "b";

private interface Op {
  fn N() -> i32;
  default fn Do(a: i32) -> i32 { return a + Self.N(); }
}

impl i32 as Op { fn N() -> i32 { return 1; } }

fn Callb(generic T: Op) -> i32 { return T.Do(2); }
fn Ownb() -> i32 { return Callb(i32); }
