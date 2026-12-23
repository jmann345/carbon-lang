// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
//
// Differential test: the right operand of a simple assignment reads the value
// that the left operand has before the assignment, in a nested literal, through
// a pointer and in a call that builds its result in place. That does not depend
// on whether something before the assignment needs its type to be complete.

import Core library "io";

class Pair {
  var x: i32;
  var y: i32;
  impl as Core.Copy {
    // The result is built one field at a time.
    fn Op(self) -> Self {
      returned var result: Pair = {.x = 0, .y = 0};
      result.x = self.x;
      result.y = self.y;
      return var;
    }
  }
}

class Quad {
  var a: Pair;
  var b: Pair;
}

class Tagged {
  var tag: i32;
  var p: Pair;
}

// In this file, nothing before these assignments needs the type of the left
// operand to be complete.
fn SetQuad(q: Quad*, a: Pair, b: Pair) { *q = {.a = a, .b = b}; }

fn SetTuple(t: (i32, i32)*, x: i32*, y: i32*) { *t = (*x, *y); }

fn SetInGeneric[T: Core.Copy](t: (T, T)*, x: T, y: T) { *t = (x, y); }

fn SetInTemplate[template T: type](s: T*, x: Pair, y: Pair) {
  *s = {.x = x, .y = y};
}

fn SetStruct(s: {.x: Pair, .y: Pair}*, x: Pair, y: Pair) {
  SetInTemplate(s, x, y);
}

fn PrintPair(p: Pair) { Core.Print(p.x * 10 + p.y); }

fn PrintTagged(t: Tagged) {
  Core.Print(t.tag * 100 + t.p.x * 10 + t.p.y);
}

fn Identity(x: i32) -> i32 { return x; }

fn ReadX(p: Pair*) -> i32 { return p->x; }

fn Swapped(p: Pair) -> Pair {
  returned var result: Pair = {.x = 0, .y = 0};
  result.x = p.y;
  result.y = p.x;
  return var;
}

fn SwappedAt(p: Pair*) -> Pair { return {.x = p->y, .y = p->x}; }

fn SwapElements[T: Core.Copy](ref t: (T, T)) { t = (t.1, t.0); }

fn SwapInTemplate[template T: type](ref t: T) { t = {.x = t.y, .y = t.x}; }

class Both { var n: i32; }
class SwapOf { var p: Pair*; }
impl Both as Core.As(Pair) {
  fn Convert(self) -> Pair { return {.x = self.n, .y = self.n}; }
}
impl SwapOf as Core.As(Pair) {
  fn Convert(self) -> Pair { return SwappedAt(self.p); }
}

// Only the conversion of the right operand depends on the template.
fn ConvertInTemplate[template T: type](p: Pair*, from: T) { *p = from as Pair; }

fn ConvertElementInTemplate[template T: type](ref g: Tagged, from: T) {
  g = {.tag = g.p.y, .p = from as Pair};
}

fn Run() -> i32 {
  // Nested objects.
  var q: Quad = {.a = {.x = 1, .y = 2}, .b = {.x = 3, .y = 4}};
  q = {.a = q.b, .b = q.a};
  PrintPair(q.a);
  PrintPair(q.b);

  var n: ((i32, i32), i32) = ((1, 2), 3);
  n = ((n.1, n.0.0), n.0.1);
  Core.Print(n.0.0 * 100 + n.0.1 * 10 + n.1);

  // The read goes through a pointer or a call.
  var p: Pair = {.x = 1, .y = 2};
  let at: Pair* = &p;
  *at = {.x = p.y, .y = p.x};
  PrintPair(p);

  p = {.x = 1, .y = 2};
  p = {.x = Identity(p.y), .y = ReadX(&p)};
  PrintPair(p);

  p = {.x = 1, .y = 2};
  p = Swapped(p);
  PrintPair(p);

  p = {.x = 1, .y = 2};
  p = p;
  PrintPair(p);

  p = SwappedAt(&p);
  PrintPair(p);

  // Calls that build fields in place, in another order than the class has them.
  q = {.b = Swapped(q.a), .a = SwappedAt(&q.b)};
  PrintPair(q.a);
  PrintPair(q.b);

  // A call that builds a field in place follows a field that is a value.
  var g: Tagged = {.tag = 5, .p = {.x = 1, .y = 2}};
  g = {.tag = g.p.x, .p = Swapped(g.p)};
  PrintTagged(g);
  PrintTagged({.tag = g.p.x, .p = SwappedAt(&g.p)});

  // Generics.
  var t: (i32, i32) = (1, 2);
  SwapElements(ref t);
  Core.Print(t.0 * 10 + t.1);

  var u: (Pair, Pair) = ({.x = 1, .y = 2}, {.x = 4, .y = 3});
  SwapElements(ref u);
  PrintPair(u.0);

  p = {.x = 1, .y = 2};
  SwapInTemplate(ref p);
  PrintPair(p);

  ConvertInTemplate(&p, {.p = &p} as SwapOf);
  PrintPair(p);
  ConvertInTemplate(&p, {.n = 3} as Both);
  PrintPair(p);

  g = {.tag = 5, .p = {.x = 1, .y = 2}};
  ConvertElementInTemplate(ref g, {.p = &g.p} as SwapOf);
  PrintTagged(g);
  ConvertElementInTemplate(ref g, {.n = 7} as Both);
  PrintTagged(g);

  // The first uses of a type.
  q = {.a = {.x = 1, .y = 2}, .b = {.x = 3, .y = 4}};
  SetQuad(&q, q.b, q.a);
  PrintPair(q.a);
  PrintPair(q.b);

  t = (1, 2);
  SetTuple(&t, &t.1, &t.0);
  Core.Print(t.0 * 10 + t.1);

  u = ({.x = 1, .y = 2}, {.x = 3, .y = 4});
  SetInGeneric(&u, u.1, u.0);
  PrintPair(u.0);
  PrintPair(u.1);

  var s: {.x: Pair, .y: Pair} =
      {.x = {.x = 1, .y = 2}, .y = {.x = 3, .y = 4}};
  SetStruct(&s, s.y, s.x);
  PrintPair(s.x);
  PrintPair(s.y);
  return 0;
}
