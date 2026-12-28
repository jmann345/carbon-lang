// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Integrated templates
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//   12
//   50
//   150
//   1150
//   1150
//
// In a template whose pointer parameter's pointee type depends on a parameter,
// a `let ref` binding of `*p` names the pointee: a field write, a method that
// takes `ref self`, an assignment, a second `let ref` of the first, and a
// binding of type `T` all change the caller's object, and a `let` binding
// copies it (docs/design/values.md, "Reference expressions").

import Core library "io";

class Counter {
  var n: i32;
  fn Bump(ref self: Self) { self.n += 10; }
  fn Get(self: Self) -> i32 { return self.n; }
}

fn Increment[template T: type](p: T*) {
  let ref counter: Counter = *p;
  counter.n += 1;
}
fn ViaMethod[template T: type](p: T*) -> i32 {
  let ref counter: Counter = *p;
  counter.Bump();
  return counter.Get();
}
fn Assign[template T: type](p: T*) {
  let ref counter: Counter = *p;
  counter = {.n = 50};
}
fn Twice[template T: type](p: T*) {
  let ref a: Counter = *p;
  let ref b: Counter = a;
  b.n += 100;
}
fn RefOfT[template T: type](p: T*) {
  let ref a: T = *p;
  a.n += 1000;
}
fn ValueOf[template T: type](p: T*) -> i32 {
  let c: Counter = *p;
  return c.n;
}
fn Run() -> i32 {
  var c: Counter = {.n = 1};
  Increment(&c);
  Core.Print(c.n);
  Core.Print(ViaMethod(&c));
  Assign(&c);
  Core.Print(c.n);
  Twice(&c);
  Core.Print(c.n);
  RefOfT(&c);
  Core.Print(c.n);
  Core.Print(ValueOf(&c));
  return 0;
}
