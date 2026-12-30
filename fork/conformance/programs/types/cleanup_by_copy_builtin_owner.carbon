// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   -1
//   7
//   -7
//   7
//   50
//   -7
//
// A local Int has the same spelling and width as Core.Int. A pointer can
// also have an impl in the file of its pointee. Check the prelude types
// independently by requiring their actual trivial destruction witnesses.

import Core library "io";

fn RequireTrivial[T: Core.TrivialDestroy](unused x: T) {}

class Int(N: Core.IntLiteral) { adapt Core.Int(N); }
impl Int(32) as Core.DestroyImpl {
  fn Op(ref self) { Core.Print(-(self as i32)); }
}
fn Number(n: i32) -> Int(32) { return (n + 0) as Int(32); }
fn Show(x: Int(32)) { Core.Print(x as i32); }

class Local { var n: i32; }
impl Local* as Core.DestroyImpl {
  fn Op(ref self) { Core.Print(-(self->n)); }
}
fn Pointer(p: Local*) -> Local* { return p; }
fn Read(p: Local*) { Core.Print(p->n); }

fn Run() {
  RequireTrivial(());
  RequireTrivial(true);
  RequireTrivial(1 as i32);
  RequireTrivial(1 as u32);
  RequireTrivial(1.0 as f64);

  Show(Number(1));
  var local: Local = {.n = 7};
  Read(Pointer(&local));
  var named: Local* = Pointer(&local);
  Read(named);
  Core.Print(50);
}
