// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Definition-checked variadics
// KNOWN-FAIL: OUTPUT-MISMATCH an object of a class that is passed by copy is never destroyed if it is made in an expanded expression or by the conversion of an element of a pack
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1001
//   1002
//   -2
//   -1
//   1003
//   1004
//   -4
//   -3
//   1005
//   1006
//   -6
//   -5
//
// The arguments of a call are temporaries of the statement around it, so they are
// destroyed after the call, in reverse order (docs/design/values.md, "Object
// destruction"). That holds for the arguments that a pack expansion gives too.

import Core library "io";

class Handle {
  adapt i32;
  fn Get(self) -> i32 { return self as i32; }
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-(self as i32)); } }
}
fn Same(n: i32) -> i32 { return n; }
fn Open(n: i32) -> Handle { return Same(n) as Handle; }

class Path {
  var n: i32;
  impl as Core.Copy { fn Op(self) -> Self { return {.n = self.n}; } }
}
impl Path as Core.ImplicitAs(Handle) {
  fn Convert(self) -> Handle { return Open(self.n); }
}

fn UseAll(... each handle: Handle) { ... Core.Print(1000 + (each handle).Get()); }
fn OpenAll(... each n: i32) { UseAll(... Open(each n)); }
fn ConvertAll(... each path: Path) { UseAll(... each path); }
fn UsePairs(... each pair: (Handle, i32)) {
  ... Core.Print((each pair).1 + (each pair).0.Get());
}
fn ConvertPairs(... each pair: (Path, i32)) { UsePairs(... each pair); }

fn Run() {
  OpenAll(1, 2);
  let three: Path = {.n = 3};
  let four: Path = {.n = 4};
  ConvertAll(three, four);
  ConvertPairs(({.n = 5}, 1000), ({.n = 6}, 1000));
}
