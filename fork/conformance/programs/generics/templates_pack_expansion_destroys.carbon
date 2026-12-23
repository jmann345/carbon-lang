// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Integrated templates
// KNOWN-FAIL: OUTPUT-MISMATCH in a template, an object that a call with a dependent argument makes inside a pack expansion is never destroyed
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   4
//   1004
//   5
//   1005
//
// The expansion runs its statement once for each element of the pack
// (docs/design/variadics.md, "Pack expansion expressions and statements"), and
// the object that `Make` returns is a temporary of the statement that holds the
// call, so it is destroyed there. Without a template parameter, the compiler
// refuses the expansion with a "semantics TODO".

import Core library "io";

class Object {
  var id: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(1000 + self.id); }
  }
}
fn Make(id: i32) -> Object { return {.id = id}; }
fn Use(object: Object) -> i32 { return object.id; }

fn F[template T: type](x: T, ... each y: i32) {
  ... if (each y > 0) { Core.Print(Use(Make(each y + x))); }
}

fn Run() -> i32 {
  F(1 as i32, 3, 4);
  return 0;
}
