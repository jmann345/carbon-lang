// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Integrated templates
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   12
//   24
//   17
//   39
//   17
//   127
//   17
//   49
//
// Differential runtime test for deducing `template` parameters through
// generic class arguments (single, pointer, nested, multi-parameter,
// interface-constrained, imported `Core.Optional(T)`, value parameter `Vec(N)`,
// and `impl forall [template T: type] Box(T) as Measure`).

import Core library "io";

fn Seed(x: i32) -> i32 {
  return x * 5 - 3;
}

class Holder(T: type) {
  var item: T;
}

class CopyHolder(T: Core.Copy) {
  var item: T;
}

class Pair(T: type, U: type) {
  var first: T;
  var second: U;
}

class Vec(template N: i32) {
  var tag: i32;
}

class Box(T: type) {
  var item: T;
}

interface Measure {
  fn Score(self) -> i32;
}

impl forall [template T: type] Box(T) as Measure {
  fn Score(self) -> i32 {
    return (self.item as i32) + 10;
  }
}

fn GetHolder[template T: type](h: Holder(T)) -> T {
  return h.item;
}

fn GetHolderPtr[template T: type](h: Holder(T)*) -> T {
  return h->item;
}

fn UnwrapNested[template T: type](h: Holder(Holder(T))) -> T {
  return h.item.item;
}

fn SumPair[template T: type, template U: type](p: Pair(T, U)) -> i32 {
  return (p.first as i32) + (p.second as i32);
}

fn GetCopyHolder[template T: type](h: CopyHolder(T)) -> T {
  return h.item;
}

fn UnwrapOptOr[template T: type](o: Core.Optional(T), fallback: T) -> T {
  if (o.HasValue()) {
    return o.Get();
  }
  return fallback;
}

fn SizeVec[template N: i32](v: Vec(N)) -> i32 {
  return N + v.tag;
}

fn Run() -> i32 {
  let s1: i32 = Seed(3);
  let s2: i32 = Seed(4);
  let s3: i32 = Seed(6);

  var h: Holder(i32) = {.item = s1};
  Core.Print(GetHolder(h));
  Core.Print(GetHolderPtr(&h) * 2);

  let nested: Holder(Holder(i32)) = {.item = {.item = s2}};
  Core.Print(UnwrapNested(nested));

  let p: Pair(i32, i64) = {.first = s1, .second = s3 as i64};
  Core.Print(SumPair(p));

  let ch: CopyHolder(i32) = {.item = s2};
  Core.Print(GetCopyHolder(ch));

  let neg_one: i32 = -1;
  let hundred: i32 = 100;
  Core.Print(UnwrapOptOr(Core.Optional(i32).Some(s3), neg_one) +
             UnwrapOptOr(Core.Optional(i32).None(), hundred));

  let v: Vec(5) = {.tag = s1};
  Core.Print(SizeVec(v));

  let b1: Box(i32) = {.item = s1};
  let b2: Box(i64) = {.item = s2 as i64};
  Core.Print(b1.(Measure.Score)() + b2.(Measure.Score)());

  return 0;
}
