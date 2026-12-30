// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   102
//   -1
//   5
//   102
//   -3
//   6
//   102
//   -4
//   9999
//   -102
//   -102
//   -102
//   -2
//
// The proof of `Core.Movable` can hold for a class without a constraint on its
// parameter, or come from a constraint that names the class. An assignment to the
// class destroys the old value in both cases. A copy prints its number, which is
// 100 more, and a destroyed object prints minus its number.

import Core library "io";

class Owner {
  var n: i32;
  impl as Core.Copy {
    fn Op(self) -> Self {
      Core.Print(self.n + 100);
      return {.n = self.n + 100};
    }
  }
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.n); } }
}

class Number(N: Core.IntLiteral) {
  var o: Owner;
  var u: Core.UInt(N);
}
fn SetNumber[N: Core.IntLiteral](p: Number(N)*, o: Owner, u: Core.UInt(N)) {
  *p = {.o = o, .u = u};
}

class WithEmptyArray(T: type) {
  var o: Owner;
  var z: array(T, 0);
}
fn SetWithEmptyArray[T: type](p: WithEmptyArray(T)*, o: Owner) {
  *p = {.o = o, .z = ()};
}

class Box(T: type) { var v: T; }
fn Put[T: Core.Copy & Core.Destroy where Box(.Self) impls Core.Movable](
    ref a: Box(T), b: T) {
  a = {.v = b};
}

fn Run() {
  var o: Owner = {.n = 2};
  var i: Number(32) = {.o = {.n = 1}, .u = 3};
  SetNumber(&i, o, 5);
  Core.Print(i.u as i32);
  var z: WithEmptyArray(Owner) = {.o = {.n = 3}, .z = ()};
  SetWithEmptyArray(&z, o);
  Core.Print(6);
  var b: Box(Owner) = {.v = {.n = 4}};
  Put(ref b, o);
  Core.Print(9999);
}
