// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   -1
//   1000
//   3
//   103
//   -2
//   2000
//   203
//   -103
//   3000
//   4
//   5
//   105
//   104
//   -5
//   -4
//   4000
//   6
//   7
//   8
//   9
//   -7
//   -6
//   5000
//   10
//   110
//   -203
//   -10
//   6000
//   -9
//   -8
//   -104
//   -105
//   -3
//   -110
//
// An assignment destroys the old value of the left side after the right side
// is evaluated, and then moves the new value in (docs/design/assignment.md).
// An object prints its number when it is made and minus that when it is
// destroyed; a copy adds 100. Here the bytes of the object move it: a whole
// variable, `a = a`, a tuple that swaps its elements, a struct, and a template.

import Core library "io";

class Obj {
  var n: i32;
  fn Make(n: i32) -> Obj {
    Core.Print(n);
    return {.n = n};
  }
  impl as Core.Copy {
    fn Op(self) -> Obj {
      Core.Print(self.n + 100);
      return {.n = self.n + 100};
    }
  }
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-self.n); }
  }
}

fn AssignTemplate[template T: type](ref a: T, b: T) { a = b; }

fn Run() -> i32 {
  var a: Obj = Obj.Make(1);
  a = Obj.Make(2);
  Core.Print(1000);
  var b: Obj = Obj.Make(3);
  a = b;
  Core.Print(2000);
  a = a;
  Core.Print(3000);
  var t: (Obj, Obj) = (Obj.Make(4), Obj.Make(5));
  t = (t.1, t.0);
  Core.Print(4000);
  var p: {.x: Obj, .y: Obj} = {.x = Obj.Make(6), .y = Obj.Make(7)};
  p = {.x = Obj.Make(8), .y = Obj.Make(9)};
  Core.Print(5000);
  AssignTemplate(ref a, Obj.Make(10));
  Core.Print(6000);
  return 0;
}
