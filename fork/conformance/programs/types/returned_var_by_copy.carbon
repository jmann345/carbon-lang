// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   100
//   -1
//   2
//   100
//   -2
//   3
//   100
//   -3
//   60
//   4
//   70
//   -70
//   -60
//   100
//   -4
//   5
//   100
//   -5
//   6
//   100
//   -6
//
// The object of a `returned var` is the one that `return var` gives to the caller
// (docs/design/control_flow/return.md), so it is not destroyed in the function,
// also if its class is passed by copy. The caller destroys it once. Other
// variables of the function are destroyed there.

import Core library "io";

// The destructor changes what the object points to, as one that frees memory
// does.
class Owner {
  adapt i32*;
  fn Read(self) -> i32 { return *(self as i32*); }
  impl as Core.DestroyImpl {
    fn Op(ref self) {
      Core.Print(-self.Read());
      *(self as i32*) = 9000;
    }
  }
}
var cells: array(i32, 100);
var used: i32 = 0;
fn NewCell(n: i32) -> i32* {
  cells[used] = n;
  used += 1;
  return &cells[used - 1];
}
fn New(n: i32) -> Owner {
  Core.Print(n);
  return NewCell(n) as Owner;
}

fn Make(n: i32) -> Owner {
  returned var owner: Owner = New(n);
  return var;
}
fn InBranch(n: i32) -> Owner {
  if (n == 0) {
    returned var zero: Owner = New(0);
    return var;
  } else {
    returned var owner: Owner = New(n);
    if (n == 2) { return var; }
    return var;
  }
  return New(9);
}
fn InLoop(n: i32) -> Owner {
  var i: i32 = 0;
  while (true) {
    if (i == n) {
      returned var owner: Owner = New(i);
      return var;
    }
    i += 1;
  }
  return New(9);
}
fn BesideOthers(n: i32) -> Owner {
  var unused before: Owner = New(60);
  returned var owner: Owner = New(n);
  var unused after: Owner = New(70);
  return var;
}
fn MakeTuple(n: i32) -> (Owner,) {
  returned var owners: (Owner,) = (New(n),);
  return var;
}fn InPattern(n: i32) -> Owner {
  returned var {.owner = owner: Owner} = {.owner = New(n)};
  return var;
}

fn Run() -> i32 {
  if (true) {
    var unused owner: Owner = Make(1);
    Core.Print(100);
  }
  if (true) {
    var unused owner: Owner = InBranch(2);
    Core.Print(100);
  }
  if (true) {
    var unused owner: Owner = InLoop(3);
    Core.Print(100);
  }
  if (true) {
    var unused owner: Owner = BesideOthers(4);
    Core.Print(100);
  }
  if (true) {
    var unused owners: (Owner,) = MakeTuple(5);
    Core.Print(100);
  }
  if (true) {
    var unused owner: Owner = InPattern(6);
    Core.Print(100);
  }
  return 0;
}
