// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   101
//   5
//   -101
//   50
//   102
//   2
//   5
//   -2
//   -102
//   50
//   103
//   -103
//   50
//   201
//   5
//   -201
//
// `Source` adapts a tuple. A new `Source` that is passed as a value is
// destroyed as a `Source`, and not as the tuple whose elements are read. A new
// `Single` that is converted with `as` becomes the variable, and is destroyed
// once.

import Core library "io";

class Object {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}
fn Make(id: i32) -> Object {
  Core.Print(id);
  return {.id = id};
}

class Source {
  adapt (i32, i32);
  impl as Core.DestroyImpl {
    fn Op(ref self) {
      let pair: (i32, i32) = self as (i32, i32);
      Core.Print(-(100 + pair.0));
    }
  }
}
fn MakePair(id: i32) -> (i32, i32) { return (id, 0); }
fn MakeSource(id: i32) -> Source {
  Core.Print(100 + id);
  return MakePair(id) as Source;
}
impl Source as Core.ImplicitAs(Object) {
  fn Convert(self) -> Object {
    let pair: (i32, i32) = self as (i32, i32);
    return Make(pair.0);
  }
}

class Single {
  adapt (i32,);
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-(self as (i32,)).0); }
  }
}
fn MakeOne(id: i32) -> (i32,) { return (id,); }
class Number { var id: i32; }
impl Number as Core.As(Single) {
  fn Convert(self) -> Single {
    Core.Print(self.id);
    return MakeOne(self.id) as Single;
  }
}

fn UseSource(unused source: Source) { Core.Print(5); }
fn UseObject(unused object: Object) { Core.Print(5); }

fn Run() {
  UseSource(MakeSource(1));
  Core.Print(50);
  UseObject(MakeSource(2));
  Core.Print(50);
  MakeSource(3);
  Core.Print(50);
  let number: Number = {.id = 201};
  var unused single: Single = number as Single;
  Core.Print(5);
}
