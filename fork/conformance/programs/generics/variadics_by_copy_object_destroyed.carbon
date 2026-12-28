// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Definition-checked variadics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1001
//   -1
//   1002
//   -2
//   -3
//   -4
//   2005
//   -5
//   2006
//   -6
//
// An expanded statement runs once for each element (docs/design/variadics.md,
// "Pack expansion expressions and statements"), so each one destroys the objects
// that it makes, also if their class is passed by copy.

import Core library "io";

class Handle {
  adapt i32;
  fn Get(self) -> i32 { return self as i32; }
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-(self as i32)); } }
}
fn Same(n: i32) -> i32 { return n; }
fn Open(n: i32) -> Handle { return Same(n) as Handle; }

class InPlace {
  var n: i32;
  var pad: i64;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.n); } }
}
fn Make(n: i32) -> InPlace { return {.n = n, .pad = 0}; }

fn Use(handle: Handle) { Core.Print(1000 + handle.Get()); }
fn UseInPlace(object: InPlace) { Core.Print(2000 + object.n); }

fn Argument(... each n: i32) { ... Use(Open(each n)); }
fn Discarded(... each n: i32) { ... Open(each n); }
fn InPlaceArgument(... each n: i32) { ... UseInPlace(Make(each n)); }

fn Run() {
  Argument(1, 2);
  Discarded(3, 4);
  InPlaceArgument(5, 6);
}
