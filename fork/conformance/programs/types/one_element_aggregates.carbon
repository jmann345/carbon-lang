// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: tuple/array library parts
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//   3
//   -3
//   4
//   40000
//   5
//   7
//   108
//   9
//   210
//   16
//   -15
//   118
//   19
//   41
//   42
//   7
//   -4
//   -2
//
// A tuple or struct with one element holds that element like any other tuple or
// struct (docs/design/tuples.md), whatever its type is: a class that is
// destroyed once and has the address of its storage from the start, or an
// integer, also in a generic and a template that is used with both.

import Core library "io";

class Item {
  var id: i32;
  var padding: i64;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}

// Each copy adds 100.
class Counted { var id: i32; var padding: i64; }
impl Counted as Core.Copy {
  fn Op(self) -> Counted { return {.id = self.id + 100, .padding = 0}; }
}

fn MakeItem(id: i32) -> Item { return {.id = id, .padding = 0}; }
fn MakeCounted(id: i32) -> Counted { return {.id = id, .padding = 0}; }

fn One(id: i32) -> (Item,) { return (MakeItem(id),); }
fn Increment(ref x: (Item,)) { x.0.id = x.0.id + 1; }
fn Id(x: (Item,)) -> i32 { return x.0.id; }
fn Own(var x: (Item,)) { x.0.id = 15; }

class Holder { var nested: {.t: {.item: Item, .n: i32}}; var last: i32; }

fn Wrap[T: Core.Copy & Core.Destroy](x: T) -> (T,) { return (x,); }
fn WrapTemplate[template T: type](x: T) -> (T,) {
  var y: (T,) = (x,);
  return y;
}
class Generic(T: type) { var v: (T,); }

class Box(T: type) { adapt T; }
impl Box(i32) as Core.Copy { fn Op(self) -> Box(i32) = "primitive_copy"; }

fn Run() -> i32 {
  var x: (Item,) = One(1);
  Increment(ref x);
  Core.Print(Id(x));
  Core.Print(Id(One(3)));

  var holder: Holder = {
      .nested = {.t = {.item = MakeItem(4), .n = 40000}}, .last = 5};
  Core.Print(holder.nested.t.item.id);
  Core.Print(holder.nested.t.n);
  Core.Print(holder.last);

  Core.Print(Wrap(7 as i32).0);
  Core.Print(Wrap(MakeCounted(8)).0.id);
  Core.Print(WrapTemplate(9 as i32).0);
  Core.Print(WrapTemplate(MakeCounted(10)).0.id);
  var box: Generic(Counted) = {.v = (MakeCounted(16),)};
  Core.Print(box.v.0.id);
  Own((MakeItem(14),));

  var list: array((Counted,), 2) = ((MakeCounted(17),), (MakeCounted(18),));
  var copy: (Counted,) = list[1];
  Core.Print(copy.0.id);
  list[0] = (MakeCounted(19),);
  Core.Print(list[0].0.id);

  // Elements that are adapters, which are passed as what they adapt.
  Core.Print(Wrap((41 as i32) as Box(i32)).0 as i32);
  let qualified: Box(const (Box(i32),)) =
      Wrap((42 as i32) as Box(i32)) as Box(const (Box(i32),));
  Core.Print(((qualified as const (Box(i32),)) as (Box(i32),)).0 as i32);
  var n: i32 = 7;
  let pointer: Core.Optional(i32*) = Core.Optional(i32*).Some(&n);
  var optional: (Core.Optional(i32*),) = Wrap(pointer);
  if (optional.0.HasValue()) { Core.Print(*optional.0.Get()); }

  // An element without a value.
  var unused empty: ((),) = Wrap(());
  var unused empty_field: Generic(()) = {.v = ((),)};
  return 0;
}
