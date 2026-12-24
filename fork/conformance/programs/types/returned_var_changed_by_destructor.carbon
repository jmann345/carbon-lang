// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// KNOWN-FAIL: OUTPUT-MISMATCH `return var` reads an object that is passed by copy before the destructors of the other variables run
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   -1
//   2
//   100
//   -2
//
// A `returned var` is the object that the caller gets (docs/design/values.md,
// "Declared `returned` variable"), also if its class is passed by copy. So the
// caller sees what the destructor of another variable of the function does to it.

import Core library "io";

class Owner {
  adapt i32*;
  impl as Core.DestroyImpl {
    fn Op(ref self) {
      Core.Print(-*(self as i32*));
      *(self as i32*) = 9000;
    }
  }
}
var cells: array(i32, 100);
var used: i32 = 0;
fn NewCell(n: i32) -> i32* {
  Core.Print(n);
  cells[used] = n;
  used += 1;
  return &cells[used - 1];
}
fn New(n: i32) -> Owner { return NewCell(n) as Owner; }

// The destructor replaces the object that `owner` points to.
class ReplaceOwner {
  var owner: Owner*;
  var number: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) {
      let cell: i32** = self.owner unsafe as i32**;
      Core.Print(-**cell);
      **cell = 9000;
      *cell = NewCell(self.number);
    }
  }
}

fn Make() -> Owner {
  returned var owner: Owner = New(1);
  var unused replace: ReplaceOwner = {.owner = &owner, .number = 2};
  return var;
}

fn Run() -> i32 {
  var unused owner: Owner = Make();
  Core.Print(100);
  return 0;
}
