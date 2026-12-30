// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   11
//   -11
//   -1
//   0
//   2
//   12
//   -102
//   -12
//   -2
//   0
//
// Discard the whole result while the argument is still alive. The first
// result contains a Token inside a one-element tuple inside a struct. The
// second has its own destructor, which runs before the same nested field.
// Neither result has a deduced return type.

import Core library "io";

class Source {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}
fn Make(id: i32) -> Source {
  Core.Print(id);
  return {.id = id};
}

class Token {
  adapt i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-(self as i32)); }
  }
}
fn Tag(id: i32) -> Token {
  Core.Print(id);
  return (id + 0) as Token;
}

fn Nest(x: Source) -> {.item: (Token,)} {
  return {.item = (Tag(x.id + 10),)};
}

class Whole {
  var item: (Token,);
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id - 100); } }
}
fn Build(x: Source) -> Whole {
  return {.item = (Tag(x.id + 10),), .id = x.id};
}

fn Run() {
  Nest(Make(1));
  Core.Print(0);
  Build(Make(2));
  Core.Print(0);
}
