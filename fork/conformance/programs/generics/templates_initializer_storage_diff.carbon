// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Integrated templates
// EXPECT-EXIT: 0
//
// What a template initializes in place is an object of each instantiation:
// every function here is instantiated for `i32`, `i16` and `i8`, and each must
// do what the same function does with the type written in (proposal 2200, "Use
// of dependent value is dependent"). `Make` prints the number of the object
// that it makes, and an object prints its negated number when it is destroyed.
// `P` is initialized from literals with a call as an element, and `Q` from
// literals with an explicit conversion of the template's parameter as an
// element. The elements are not always in the order of the fields. The order of
// destruction is the subject of types/class_destroy_order_diff. Differential
// pair: templates_initializer_storage_diff.diff.cpp computes the expected lines with
// the same templates in C++17 (no EXPECT-STDOUT).

import Core library "io";

class Item {
  var id: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-self.id); }
  }
}

fn Make(id: i32) -> Item {
  Core.Print(id);
  return {.id = id};
}

class P { var item: Item; var n: i32; }
class Nest { var p: P; var last: Item; }
class Two { var items: array(Item, 2); var n: i32; }
base class Base { var item: Item; }
class Derived { extend base: Base; var n: i32; }

fn Value(p: P) -> i32 { return p.item.id * 1000 + p.n; }
fn ByVar(var p: P, n: i32) -> i32 {
  p.item.id += n;
  return p.item.id * 1000 + p.n;
}
fn OfNest(x: Nest) -> i32 {
  return x.p.item.id * 1000 + x.p.n * 10 + x.last.id;
}
fn OfTwo(x: Two) -> i32 {
  return x.items[0].id * 1000 + x.items[1].id * 100 + x.n;
}
fn OfDerived(x: Derived) -> i32 { return x.item.id * 1000 + x.n; }

interface HasValue {
  let Number: i32;
  fn Of(self, p: P) -> i32;
}
impl i32 as HasValue where .Number = 32 {
  fn Of(self, p: P) -> i32 { return p.n + self; }
}
impl i16 as HasValue where .Number = 16 {
  fn Of(self, p: P) -> i32 { return p.n - self; }
}
impl i8 as HasValue where .Number = 8 {
  fn Of(self, p: P) -> i32 { return p.n * self; }
}

// The literals are arguments, and what is bound, returned and assigned.
fn Calls[template T: Core.Copy & HasValue](n: T) {
  Core.Print(Value({.item = Make(1), .n = n}));
  Core.Print(Value({.n = n, .item = Make(2)}));
  Core.Print(ByVar({.item = Make(3), .n = n}, 1));
  Core.Print(OfNest({.p = {.n = n, .item = Make(4)}, .last = Make(5)}));
  Core.Print(OfTwo({.items = (Make(6), Make(7)), .n = n}));
  Core.Print(OfDerived({.base = {.item = Make(8)}, .n = n}));
  Core.Print(n.(HasValue.Of)({.item = Make(9), .n = 100}));
  Core.Print(({.item = Make(10), .n = n} as P).n);
}

fn Result[template T: Core.Copy](n: T) -> P {
  return {.item = Make(11), .n = n};
}

fn Bindings[template T: Core.Copy](n: T) {
  let a: P = {.item = Make(12), .n = n};
  var b: P = {.n = n, .item = Make(13)};
  let c: P = Result(n);
  Core.Print(Value(a) + Value(b) + Value(c));
}

// Every element is a constant in each instantiation, and the literals make
// objects nevertheless.
fn Constants[template T: HasValue](unused n: T) {
  Core.Print(Value({.item = {.id = 71}, .n = T.Number} as P));
  Core.Print(ByVar({.n = T.Number, .item = {.id = 72}} as P, 1));
  let a: P = {.item = {.id = 73}, .n = T.Number} as P;
  var b: P = {.item = {.id = 74}, .n = T.Number} as P;
  Core.Print(OfNest({.p = {.item = {.id = 75}, .n = T.Number} as P,
                     .last = {.id = 76} as Item} as Nest));
  Core.Print(Value(a) + Value(b) + ({.item = {.id = 77}, .n = 7} as P).n);
}

impl i32 as Core.As(Item) { fn Convert(self) -> Item { return Make(self); } }
impl i16 as Core.As(Item) { fn Convert(self) -> Item { return Make(20); } }
impl i8 as Core.As(Item) { fn Convert(self) -> Item { return Make(30); } }

class Q { var n: i32; var item: Item; var last: Item; }
fn OfQ(q: Q) -> i32 { return q.n * 1000 + q.item.id * 100 + q.last.id; }
fn QByVar(var q: Q) -> i32 {
  q.item.id += 1;
  return OfQ(q);
}

class R { var q: Q; var k: i32; }
fn OfR(r: R) -> i32 { return OfQ(r.q) + r.k; }

fn Converted[template T: Core.Copy](x: T, n: i32) {
  Core.Print(OfQ({.n = n, .item = x as Item, .last = Make(14)}));
  Core.Print(OfQ({.item = Make(15), .last = x as Item, .n = n}));
  Core.Print(QByVar({.item = x as Item, .n = n, .last = x as Item}));
  Core.Print(
      OfR({.q = {.item = x as Item, .n = 4, .last = Make(21)} as Q, .k = x}));
  let q: Q = {.item = x as Item, .n = n, .last = Make(16)};
  var r: Q = {.n = n, .item = x as Item, .last = x as Item};
  Core.Print(OfQ(q) + OfQ(r));
}

// The same with the types written in.
fn Written(n: i32) {
  Core.Print(Value({.n = n, .item = Make(2)}));
  Core.Print(ByVar({.n = n, .item = Make(3)}, 1));
  let x: Nest = {.p = {.n = n, .item = Make(4)}, .last = Make(5)};
  var q: Q = {.item = n as Item, .last = Make(16), .n = n};
  Core.Print(OfNest(x) + OfQ(q));
}

fn Run() -> i32 {
  Calls(40 as i32);
  Calls(41 as i16);
  Calls(42 as i8);
  Bindings(50 as i32);
  Bindings(51 as i16);
  Bindings(52 as i8);
  Constants(0 as i32);
  Constants(0 as i16);
  Constants(0 as i8);
  Converted(17 as i32, 1);
  Converted(18 as i16, 2);
  Converted(19 as i8, 3);
  Written(60);
  return 0;
}
