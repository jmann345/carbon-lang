// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//
// An Optional of a pointer is usable in a checked conditional.

import Core library "io";
fn S[T: type](p: T*) -> Core.Optional(T*) { return Core.Optional(T*).Some(p); }
fn G[T: type](c: bool, p: T*) -> bool {
  let o: Core.Optional(T*) = if c then S(p) else S(p);
  return o.HasValue();
}
fn Run() { var a: i32 = 7; if (G(true, &a)) { Core.Print(1); } }
