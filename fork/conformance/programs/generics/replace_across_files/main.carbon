// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   101
//   102
//   -1
//   201
//   -2
//   -101
//   103
//   104
//   -3
//   203
//   -4
//   -103
//   204
//   -5
//   202
//   -6
//   302
//   -202
//   50
//   -302
//   -204
//   -203
//   -104
//   -201
//   -102
//
// Checked generics of another library destroy the value that they replace, for a
// type of that library and for one that it does not know, and so does a generic
// here for an imported class. An object prints minus its number when it is
// destroyed, and a copy prints its own number, which is 100 more.

import Core library "io";
import library "owner";

class Tag {
  var n: i32;
  impl as Core.Copy {
    fn Op(self) -> Self {
      Core.Print(self.n + 100);
      return {.n = self.n + 100};
    }
  }
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.n); } }
}

fn Renew[T: Core.Copy & Core.Movable](ref b: Box(T)) { b.v = b.v; }

fn Run() {
  var a: Owner = {.n = 1, .m = 0};
  var b: Owner = {.n = 2, .m = 0};
  Swap(&a, &b);
  var c: Tag = {.n = 3};
  var d: Tag = {.n = 4};
  Swap(&c, &d);
  var e: Box(Tag) = {.v = {.n = 5}};
  Put(ref e, c);
  var f: Box(Owner) = {.v = {.n = 6, .m = 0}};
  Put(ref f, a);
  Renew(ref f);
  Core.Print(50);
}
