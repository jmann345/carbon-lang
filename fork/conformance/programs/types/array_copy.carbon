// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: tuple/array library parts
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   6
//   3
//   6
//   8
//   101
//   102
//   2
//   202
//   201
//   202
//   201
//
// An array value is copied element by element, each element by its own
// `Core.Copy`: returned from a function, passed to a generic function that
// requires `Core.Copy`, inside a struct, and with a symbolic bound. An array
// of a class with its own copy and destructor copies and destroys each element
// (docs/design/README.md, "Arrays and buffers").

import Core library "io";

class Noisy {
  var v: i32;
  impl as Core.Copy {
    fn Op(self) -> Self {
      Core.Print(100 + self.v);
      return {.v = self.v};
    }
  }
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(200 + self.v); }
  }
}

fn Dup[T: Core.Copy](x: T) -> T { return x; }

fn Sum[N: Core.IntLiteral](a: array(i32, N)) -> i32 {
  var b: array(i32, N) = a;
  var s: i32 = 0;
  for (x: i32 in b) { s += x; }
  return s;
}

fn Ret(a: array(i32, 3)) -> array(i32, 3) { return a; }

fn CopyNoisy() {
  var n: array(Noisy, 2) = ({.v = 1}, {.v = 2});
  var m: array(Noisy, 2) = n;
  Core.Print(m[1].v);
}

fn Run() -> i32 {
  let a: array(i32, 3) = (1, 2, 3);
  let b: array(i32, 3) = Ret(a);
  Core.Print(b[0] + b[1] + b[2]);
  let c: array(i32, 3) = Dup(a);
  Core.Print(c[2]);
  Core.Print(Sum(a));
  let s: {.x: array(i32, 2), .y: i32} = {.x = (7, 8), .y = 9};
  let t: {.x: array(i32, 2), .y: i32} = Dup(s);
  Core.Print(t.x[1]);
  CopyNoisy();
  return 0;
}
