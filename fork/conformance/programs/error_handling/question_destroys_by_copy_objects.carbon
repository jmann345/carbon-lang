// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: dedicated control flow constructs
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   -1
//   100
//   -2
//   100
//   -3
//   100
//   -4
//   100
//   -5
//   100
//   6
//   100
//
// The early return of `?` runs the cleanup that a `return` in its place would run
// (docs/design/error_handling.md, "Semantics and desugaring"). The object that
// `Open` returned exists at that point, so it is destroyed, also if its class is
// passed by copy.

import Core library "io";

class Handle {
  adapt i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-(self as i32)); } }
}
fn Number(n: i32) -> i32 { return n; }
fn Open(n: i32) -> Handle { return Number(n) as Handle; }

class Single {
  adapt (i32,);
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-(self as (i32,)).0); }
  }
}
fn Tuple(n: i32) -> (i32,) { return (n,); }
fn OpenSingle(n: i32) -> Single { return Tuple(n) as Single; }

fn Use(unused handle: Handle, unused n: i32) {}
fn UseSingle(unused single: Single, unused n: i32) {}
fn UseTuple(unused pair: (Handle, i32)) {}

fn Argument(x: Core.Optional(i32)) -> Core.Optional(i32) {
  Use(Open(1), x?);
  return Core.Optional(i32).None();
}
fn SingleArgument(x: Core.Optional(i32)) -> Core.Optional(i32) {
  UseSingle(OpenSingle(2), x?);
  return Core.Optional(i32).None();
}
fn Element(x: Core.Optional(i32)) -> Core.Optional(i32) {
  UseTuple((Open(3), x?));
  return Core.Optional(i32).None();
}
fn InTemplate[template T: type](n: T, x: Core.Optional(i32))
    -> Core.Optional(i32) {
  Use(Open(n), x?);
  return Core.Optional(i32).None();
}
fn SingleInTemplate[template T: type](n: T, x: Core.Optional(i32))
    -> Core.Optional(i32) {
  UseSingle(OpenSingle(n), x?);
  return Core.Optional(i32).None();
}
fn NoObject(x: Core.Optional(i32)) -> Core.Optional(i32) {
  Core.Print(6);
  Use(Open(x?), 0);
  return Core.Optional(i32).None();
}

fn Run() {
  let none: Core.Optional(i32) = Core.Optional(i32).None();
  Argument(none);
  Core.Print(100);
  SingleArgument(none);
  Core.Print(100);
  Element(none);
  Core.Print(100);
  InTemplate(4 as i32, none);
  Core.Print(100);
  SingleInTemplate(5 as i32, none);
  Core.Print(100);
  NoObject(none);
  Core.Print(100);
}
