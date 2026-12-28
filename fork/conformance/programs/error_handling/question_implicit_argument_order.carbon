// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: dedicated control flow constructs
// KNOWN-FAIL: OUTPUT-MISMATCH the conversion follows Read on success and never runs on early return
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   -2
//   -1
//   155
//   1
//   2
//   -2
//   -1
//   0
//
// The implicit conversion completes before Read starts. Both objects
// are live at Find. After cleanup, 155 marks success and 0 marks a break.

import Core library "io";

class Object {
  var id: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-self.id); }
  }
}

fn Make(id: i32) -> Object {
  Core.Print(id);
  return {.id = id};
}

class Source { var id: i32; }
fn MakeSource(id: i32) -> Source { return {.id = id}; }

impl Source as Core.ImplicitAs(Object) {
  fn Convert(self) -> Object { return Make(self.id); }
}

fn Read(unused x: Object, k: i32) -> i32 { return k; }

fn Find(id: i32) -> Core.Optional(i32) {
  if (id > 3) { return Core.Optional(i32).Some(id); }
  return Core.Optional(i32).None();
}

fn Use(x: Object, k: i32, id: i32) -> i32 {
  return 100 * x.id + 10 * k + id;
}

fn Attempt(id: i32) -> Core.Optional(i32) {
  var total: i32 = Use(MakeSource(1), Read(Make(2), 5), Find(id)?);
  return Core.Optional(i32).Some(total);
}

fn Show(result: Core.Optional(i32)) {
  if (result.HasValue()) {
    Core.Print(result.Get());
  } else {
    Core.Print(0);
  }
}

fn Run() -> i32 {
  Show(Attempt(5));
  Show(Attempt(2));
  return 0;
}
