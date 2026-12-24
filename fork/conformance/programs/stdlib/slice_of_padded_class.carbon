// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: Slices
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   3
//   3
//   7
//   4
//   5
//   6
//   1
//   2
//   3
//
// The elements of an array have padding between them if their last field does
// not end at a multiple of the alignment. A slice of the array, and a buffer,
// step over that padding, for classes and tuples. This program does not use C++, whose data layout would hide a difference between the layout that
// the compiler works out and the one that the target has.

import Core library "io";

class Item {
  var weight: i64;
  var id: i32;
  impl as Core.Copy {
    fn Op(self) -> Item { return {.weight = self.weight, .id = self.id}; }
  }
}

class Flag {
  var id: i32;
  var set: bool;
  impl as Core.Copy {
    fn Op(self) -> Flag { return {.id = self.id, .set = self.set}; }
  }
}

fn Last[T: Core.Copy & Core.Destroy](s: Core.Slice(T)) -> T {
  return s.Get(s.Size() - 1);
}

fn Run() -> i32 {
  var items: array(Item, 3) =
      ({.weight = 10, .id = 1}, {.weight = 20, .id = 2}, {.weight = 30, .id = 3});
  let slice: Core.Slice(Item) = Core.Slice(Item).FromArray(&items);
  for (item: Item in slice) { Core.Print(item.id); }
  Core.Print(Last(slice).id);

  var flags: array(Flag, 2) = ({.id = 6, .set = false}, {.id = 7, .set = true});
  Core.Print(Last(Core.Slice(Flag).FromArray(&flags)).id);

  var buffer: Core.Buf(Item) = Core.Buf(Item).Make(3, {.weight = 0, .id = 0});
  buffer.Set(0, {.weight = 40, .id = 4});
  buffer.Set(1, {.weight = 50, .id = 5});
  buffer.Set(2, {.weight = 60, .id = 6});
  for (item: Item in buffer.AsSlice()) { Core.Print(item.id); }

  var tuples: array((i64, i32), 3) = ((10, 1), (20, 2), (30, 3));
  for (t: (i64, i32) in Core.Slice((i64, i32)).FromArray(&tuples)) {
    Core.Print(t.1);
  }
  return 0;
}
