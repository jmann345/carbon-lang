// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: dedicated control flow constructs
// KNOWN-FAIL: OUTPUT-MISMATCH the early return of `?` destroys the variable whose initializer holds it, also those of its parts that are not initialized
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   -1
//   2
//   3
//   -1
//   4
//
// When `?` returns early from the initializer of a variable, only the parts of
// it that are initialized are destroyed, as a `return` in its place would do
// (docs/design/error_handling.md, "Semantics and desugaring"): nothing for
// `object`, and the first field of `pair`. The destructor prints a constant,
// because the memory that it runs on otherwise holds anything.

import Core library "io";

class Object {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(unused ref self) { Core.Print(-1); } }
}
fn Make(id: i32) -> Object { return {.id = id}; }

fn Find(id: i32) -> Core.Optional(i32) {
  if (id > 3) { return Core.Optional(i32).Some(id); }
  return Core.Optional(i32).None();
}

fn Variable(id: i32) -> Core.Optional(i32) {
  var unused object: Object = Make(Find(id)?);
  return Core.Optional(i32).None();
}

class Pair {
  var first: Object;
  var second: Object;
}
fn Field(id: i32) -> Core.Optional(i32) {
  var unused pair: Pair = {.first = Make(1), .second = Make(Find(id)?)};
  return Core.Optional(i32).None();
}

fn Run() -> i32 {
  Core.Print(1);
  Variable(5);
  Core.Print(2);
  Variable(2);
  Core.Print(3);
  Field(2);
  Core.Print(4);
  return 0;
}
