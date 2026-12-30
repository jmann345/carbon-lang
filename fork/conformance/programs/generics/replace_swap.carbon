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
//   1000
//   202
//   -102
//   2000
//   -201
//   -202
//   103
//   104
//   -3
//   203
//   -4
//   -103
//   1000
//   204
//   -104
//   2000
//   -203
//   -204
//   105
//   106
//   107
//   108
//   -6
//   -5
//   205
//   206
//   -8
//   -7
//   -106
//   -105
//   1000
//   207
//   208
//   -108
//   -107
//   2000
//   -206
//   -205
//   -208
//   -207
//
// A checked generic that proves `Core.Movable` destroys the value that it
// replaces, once, after the new one is complete (docs/design/moves.md). An object
// prints minus its number when it is destroyed, and a copy prints its own number,
// which is 100 more. The three specifics are initialized by copy, in place, and
// element by element.

import Core library "io";

class Small {
  var n: i32;
  impl as Core.Copy {
    fn Op(self) -> Self {
      Core.Print(self.n + 100);
      return {.n = self.n + 100};
    }
  }
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.n); } }
}
class Large {
  var n: i32;
  var m: i32;
  impl as Core.Copy {
    fn Op(self) -> Self {
      Core.Print(self.n + 100);
      return {.n = self.n + 100, .m = self.m};
    }
  }
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.n); } }
}

fn Swap[T: Core.Copy & Core.Movable](a: T*, b: T*) {
  var t: T = *a;
  *a = *b;
  *b = t;
}

fn Replace[T: Core.Copy & Core.Movable](ref dst: T, src: T) { dst = src; }

// Also replaces an object by a copy of itself.
fn SwapThenReplace[T: Core.Copy & Core.Movable](ref a: T, ref b: T) {
  Swap(&a, &b);
  Core.Print(1000);
  Replace(ref a, a);
  Core.Print(2000);
}

fn SmallCase() {
  var a: Small = {.n = 1};
  var b: Small = {.n = 2};
  SwapThenReplace(ref a, ref b);
}

fn LargeCase() {
  var a: Large = {.n = 3, .m = 0};
  var b: Large = {.n = 4, .m = 0};
  SwapThenReplace(ref a, ref b);
}

fn TupleCase() {
  var a: (Small, Large) = ({.n = 5}, {.n = 6, .m = 0});
  var b: (Small, Large) = ({.n = 7}, {.n = 8, .m = 0});
  SwapThenReplace(ref a, ref b);
}

fn Run() {
  SmallCase();
  LargeCase();
  TupleCase();
}
