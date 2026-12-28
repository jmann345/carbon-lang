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
//   77
//   2
//   1
//   4
//
// An array value is copied element by element, each element by its own
// `Core.Copy`: returned from a function, passed to a generic function that
// requires `Core.Copy`, inside a struct, and with a symbolic bound. An array
// of a class with its own copy and destructor copies and destroys each element.
// A program's own `impl` for an array type is used in place of the
// element-wise copy, and an array of 100000 elements is copied in a loop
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

class Pair {
  var v: i32;
  impl as Core.Copy {
    fn Op(self) -> Self { return {.v = self.v}; }
  }
}

// Copies swap the two elements.
impl array(Pair, 2) as Core.Copy {
  fn Op(self) -> Self {
    Core.Print(77);
    return (self[1], self[0]);
  }
}

fn CopyPair() {
  let p: array(Pair, 2) = ({.v = 1}, {.v = 2});
  var q: array(Pair, 2) = p;
  Core.Print(q[0].v);
  Core.Print(q[1].v);
}

fn CopyBig() {
  var big: array(i32, 100000);
  big[99999] = 4;
  var copy: array(i32, 100000) = big;
  Core.Print(copy[99999]);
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
  CopyPair();
  CopyBig();
  return 0;
}
