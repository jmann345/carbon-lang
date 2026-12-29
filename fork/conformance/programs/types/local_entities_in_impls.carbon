// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   3
//   4
//   5
//   6
//
// The functions of two impls for one class have the same name, and their
// interfaces too, because each is in a class. What the functions declare is
// different: a lambda, a class with a virtual function, and a function.

import Core library "io";

class A {
  interface I { fn Lambda() -> i32; fn Class() -> i32; fn Function() -> i32; }
}
class B {
  interface I { fn Lambda() -> i32; fn Class() -> i32; fn Function() -> i32; }
}

base class P { virtual fn V(unused self) -> i32 { return 3; } }
base class Q { virtual fn V(unused self) -> i32 { return 4; } }
fn CallP(p: P*) -> i32 { return p->V(); }
fn CallQ(q: Q*) -> i32 { return q->V(); }

class X(T: type) {}
impl forall [T: type] X(T) as A.I {
  fn Lambda() -> i32 { return (fn () -> i32 { return 1; })(); }
  fn Class() -> i32 {
    class W { extend base: P; }
    var w: W = {.base = {}};
    return CallP(&w);
  }
  fn Function() -> i32 {
    fn W() -> i32 { return 5; }
    return W();
  }
}
impl forall [T: type] X(T) as B.I {
  fn Lambda() -> i32 { return (fn () -> i32 { return 2; })(); }
  fn Class() -> i32 {
    class W { extend base: Q; }
    var w: W = {.base = {}};
    return CallQ(&w);
  }
  fn Function() -> i32 {
    fn W() -> i32 { return 6; }
    return W();
  }
}

fn Run() {
  Core.Print(X(i32).(A.I.Lambda)());
  Core.Print(X(i32).(B.I.Lambda)());
  Core.Print(X(i32).(A.I.Class)());
  Core.Print(X(i32).(B.I.Class)());
  Core.Print(X(i32).(A.I.Function)());
  Core.Print(X(i32).(B.I.Function)());
}
