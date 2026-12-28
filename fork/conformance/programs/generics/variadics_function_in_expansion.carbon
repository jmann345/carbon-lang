// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Definition-checked variadics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   -1
//   1
//   -2
//   2
//   -2
//   2
//
// A pack expansion can be the place where the body of another function is made: of
// a lambda in it, or of a template whose return type is `auto`, at its first call.
// The objects of that body are destroyed in it, as in any other function.

import Core library "io";

class Handle {
  adapt i32;
  fn Get(self) -> i32 { return self as i32; }
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-(self as i32)); } }
}
fn Same(n: i32) -> i32 { return n; }
fn Open(n: i32) -> Handle { return Same(n) as Handle; }

fn PrintAll(... each n: i32) { ... Core.Print(each n); }
fn ReadT[template T: Core.Copy](n: T) -> auto { return Open(n).Get(); }

fn Expand(... each n: i32) {
  PrintAll(... ReadT(each n));
  PrintAll(... (fn (n: i32) => Open(n).Get())(each n));
}
fn Run() {
  Core.Print(ReadT(1 as i32));
  Expand(2);
}
