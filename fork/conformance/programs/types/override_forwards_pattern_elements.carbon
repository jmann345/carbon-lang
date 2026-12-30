// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1003
//   -1003
//   7
//   2003
//   -2003
//   9
//
// The function that calls an override for a base class passes on the parameters
// of a tuple or struct pattern. A `var` among them is the object that the
// caller made: it is not copied, and it is destroyed once.

import Core library "io";

// Not copyable.
class Token {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}
class Size { var n: i32; }

base class Shape {
  var n: i32;
  virtual fn Take(unused self, (var token: Token, n: i32)) {
    token.id += n;
    Core.Print(token.id);
  }
  virtual fn Scale(unused self, var {.size = size: Size, .by = (by: i32, plus: i32)})
      -> i32 {
    size.n *= by;
    return size.n + plus;
  }
}

class Square {
  extend base: Shape;
  override fn Take(unused self, (var token: Token, n: i32)) {
    token.id += n * 2;
    Core.Print(token.id);
  }
  override fn Scale(unused self, var {.size = size: Size, .by = (by: i32, plus: i32)})
      -> i32 {
    size.n += plus;
    return size.n * by;
  }
}

fn Call(shape: Shape*) {
  shape->Take(({.id = 3} as Token, 1000));
  Core.Print(shape->Scale({.size = {.n = 2} as Size, .by = (3, 1)}) +
             shape->Scale({.size = {.n = 0} as Size, .by = (4, 0)}));
}

fn Run() {
  var shape: Shape = {.n = 0};
  var square: Square = {.base = {.n = 0}};
  Call(&shape);
  Call(&square.base);
}
