// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Integrated templates
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   21
//   -21
//   1
//   21
//   -21
//   -90
//   1111
//   7
//   -25
//   -90
//   0
//
// Each successful iteration destroys its temporary after printing 21.
// When Find returns None, `?` destroys the temporary with id 25 before
// the outer variable and skips the remaining pack element.

import Core library "io";

class Object {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}
fn Make(id: i32) -> Object { return {.id = id}; }
fn Read(x: Object) -> i32 { return x.id; }

interface Num { fn Value(self) -> i32; }
impl i32 as Num { fn Value(self) -> i32 { return self; } }
impl bool as Num { fn Value(self) -> i32 { return if self then 1 else 0; } }

fn Find(n: i32) -> Core.Optional(i32) {
  if (n < 23) { return Core.Optional(i32).Some(n); }
  return Core.Optional(i32).None();
}

fn Pack[template U: type, ... each T: Num](n: U, ... each x: each T)
    -> Core.Optional(i32) {
  var outer: Object = Make(90);
  ... if (each x.Value() > 0) {
    Core.Print(each x.Value());
    Core.Print(Find(Read(Make(20 + n)))?);
  }
  return Core.Optional(i32).Some(outer.id);
}

fn Run() -> i32 {
  if (Pack(1 as i32, 7 as i32, true).HasValue()) {
    Core.Print(1111);
  } else {
    Core.Print(0);
  }
  if (Pack(5 as i32, 7 as i32, true).HasValue()) {
    Core.Print(1111);
  } else {
    Core.Print(0);
  }
  return 0;
}
