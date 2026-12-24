// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Integrated templates
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   -1
//   100
//   1
//   -1
//   101
//
// In a template, a method is called on a new object by an access that does not
// depend on the template parameter. The object is destroyed once, also if a `?`
// in the arguments returns early (docs/design/error_handling.md, "Semantics and
// desugaring").

import Core library "io";

interface Uses { fn Get(self, k: i32) -> i32; }

class Object {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
  impl as Uses { fn Get(unused self, k: i32) -> i32 { return k; } }
}

fn Make(id: i32) -> Object { Core.Print(id); return {.id = id}; }

fn Find[T: type](unused p: T*, id: i32) -> Core.Optional(i32) {
  if (id > 3) { return Core.Optional(i32).Some(id); }
  return Core.Optional(i32).None();
}

fn Call[template T: type](p: T*, id: i32) -> Core.Optional(i32) {
  return Core.Optional(i32).Some(Make(1).(Uses.Get)(Find(p, id)?));
}

fn Run() -> i32 {
  var n: i32 = 0;
  Call(&n, 3);
  Core.Print(100);
  Call(&n, 5);
  Core.Print(101);
  return 0;
}
