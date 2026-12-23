// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: generic functions and types
// KNOWN-FAIL: COMPILE-FAIL a class that is generic or in a generic cannot have a `static var`
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
//   9
//   1
//   2
//   1
//   32
//   64
//   3
//   4
//   1
//   2
//   1
//   7
//   8
//
// A static member variable is "associated with the type itself"
// (docs/design/classes.md, "Static member variables"). So each specific of a
// generic class has a variable of its own, with the value of its initializer in
// that specific. The same goes for a class in a generic class or function.

import Core library "io";

class Plain(T: type) { static var n: i32 = 5; }

class Counter(T: type) {
  static var n: i32 = 0;
  fn Next() -> i32 {
    Self.n += 1;
    return n;
  }
}

interface HasSize { fn Size() -> i32; }
impl i32 as HasSize { fn Size() -> i32 { return 32; } }
impl i64 as HasSize { fn Size() -> i32 { return 64; } }
class Initialized(T: HasSize) { static var n: i32 = T.Size(); }

class Outer(T: type) {
  class Inner { static var n: i32 = 0; }
}

fn NextInFunction[T: type](unused p: T*) -> i32 {
  class Local { static var n: i32 = 0; }
  Local.n += 1;
  return Local.n;
}

fn Set(generic T: type, n: i32) { Plain(T).n = n; }

fn Run() -> i32 {
  Plain(i64).n = 9;
  Core.Print(Plain(i32).n);
  Core.Print(Plain(i64).n);

  Core.Print(Counter(i32).Next());
  Core.Print(Counter(i32).Next());
  Core.Print(Counter(i64).Next());

  Core.Print(Initialized(i32).n);
  Core.Print(Initialized(i64).n);

  Outer(i32).Inner.n = 3;
  Outer(i64).Inner.n = 4;
  Core.Print(Outer(i32).Inner.n);
  Core.Print(Outer(i64).Inner.n);

  var a: i32 = 0;
  var b: i64 = 0;
  Core.Print(NextInFunction(&a));
  Core.Print(NextInFunction(&a));
  Core.Print(NextInFunction(&b));

  Set(i32, 7);
  Set(i64, 8);
  Core.Print(Plain(i32).n);
  Core.Print(Plain(i64).n);
  return 0;
}
