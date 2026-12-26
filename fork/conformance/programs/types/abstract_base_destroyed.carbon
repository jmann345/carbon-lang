// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   42
//   200
//   -1
//   100
//
// An object of a class that extends an abstract class is destroyed like any
// other derived object: first the derived class's fields, in reverse order, then
// the base subobject, whose `Core.DestroyImpl` runs before its own fields are
// destroyed (docs/design/values.md, "Core.SubobjectDestroy").

import Core library "io";

class Noisy {
  var n: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(self.n); }
  }
}

abstract class Shape {
  var tag: Noisy;
  abstract fn Area(self) -> i32;
  impl as Core.DestroyImpl {
    fn Op(unused ref self) { Core.Print(-1); }
  }
}

class Rect {
  extend base: Shape;
  var w: i32;
  var h: i32;
  var extra: Noisy;
  override fn Area(self) -> i32 { return self.w * self.h; }
}

fn Area(s: Shape*) -> i32 { return s->Area(); }

fn Run() -> i32 {
  var r: Rect = {.base = {.tag = {.n = 100}}, .w = 6, .h = 7,
                 .extra = {.n = 200}};
  Core.Print(Area(&r));
  return 0;
}
