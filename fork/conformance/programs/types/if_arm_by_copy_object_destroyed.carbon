// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// KNOWN-FAIL: OUTPUT-MISMATCH an object of a class that is passed by copy is not destroyed if an arm of an `if` expression makes it
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   8
//   -1
//   11
//   -1
//   5
//   -1
//
// An object that an arm of an `if` expression makes is a temporary of the whole
// statement, or belongs to the `let` that the value is bound to. It is destroyed
// at the end of that, after its last use (docs/design/values.md, "Object
// destruction").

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

fn Yes() -> bool { return true; }

fn Let(p: i32*) {
  let owner: Owner = if not Yes() then Acquire(p, 10) else Acquire(p, 11);
  Use(owner);
}

fn Run() -> i32 {
  var x: i32 = 0;
  Use(if Yes() then Acquire(&x, 8) else Acquire(&x, 9));
  Core.Print(x);
  Let(&x);
  Core.Print(x);
  Core.Print(if Yes() then Acquire(&x, 5).Read() else 6);
  Core.Print(x);
  return 0;
}
