// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// KNOWN-FAIL: OUTPUT-MISMATCH conversions run in declaration order after the sources
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   11
//   2
//   12
//   201
//   1
//   11
//   2
//   12
//   201
//   1
//   11
//   2
//   12
//   3
//   13
//   321
//
// M prints the source number. Its conversion prints that number plus 10
// before the next source runs. The field names decide where the results go.

import Core library "io";

class S {
  var id: i32;
}

class A {
  var id: i32;
}

fn M(id: i32) -> S {
  Core.Print(id);
  return {.id = id};
}

impl S as Core.ImplicitAs(A) {
  fn Convert(self) -> A {
    Core.Print(10 + self.id);
    return {.id = self.id};
  }
}

class Inner {
  var a: A;
  var b: A;
}

class Outer {
  var x: A;
  var y: Inner;
}

fn Run() -> i32 {
  var s: {.a: A, .b: A} = {.b = M(1), .a = M(2)};
  Core.Print(100 * s.a.id + s.b.id);
  var c: Inner = {.b = M(1), .a = M(2)};
  Core.Print(100 * c.a.id + c.b.id);
  var o: Outer = {.y = {.b = M(1), .a = M(2)}, .x = M(3)};
  Core.Print(100 * o.x.id + 10 * o.y.a.id + o.y.b.id);
  return 0;
}
