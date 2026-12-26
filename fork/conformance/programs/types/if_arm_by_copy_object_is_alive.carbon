// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   8
//   11
//   12
//   13
//
// The value of an `if` expression is the value of the arm that is evaluated
// (docs/design/expressions/if.md, "Semantics"). An object that the arm makes is
// alive as long as that value is used, also if the class is passed by copy and
// the value is only a handle.

import Core library "io";

// The destructor changes what the object points to, as one that frees memory
// does.
class Owner {
  adapt i32*;
  fn Read(self) -> i32 { return *(self as i32*); }
  impl as Core.DestroyImpl {
    fn Op(ref self) { *(self as i32*) = -1; }
  }
}
fn Same(p: i32*) -> i32* { return p; }
fn Acquire(p: i32*, n: i32) -> Owner {
  *p = n;
  return Same(p) as Owner;
}
fn Use(owner: Owner) { Core.Print(owner.Read()); }
fn UseTemplate[template T: type](p: T*) {
  Use(if *p == *p then Acquire(p, 13) else Acquire(p, 14));
}

fn Run() -> i32 {
  var x: i32 = 0;
  Use(Acquire(&x, 7));
  Use(if x == -1 then Acquire(&x, 8) else Acquire(&x, 9));
  let owner: Owner = if x == 0 then Acquire(&x, 10) else Acquire(&x, 11);
  Use(owner);
  var y: i32 = 0;
  Use(if y == 0 then (if y == 1 then Acquire(&y, 14) else Acquire(&y, 12))
      else Acquire(&y, 15));
  UseTemplate(&y);
  return 0;
}
