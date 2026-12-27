// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   13
//   3
//   13
//   15
//   6
//   -6
//   -7
//
// A `var` parameter is an object of its own, which the argument initializes, also
// if its class adapts a tuple or a struct (docs/design/values.md: a `var` pattern
// creates storage). The function can change it, and it is destroyed after the
// call.

import Core library "io";

class Pair {
  adapt (i32, i32);
  impl as Core.Copy {
    fn Op(self) -> Self { return (self as (i32, i32)) as Self; }
  }
  fn Sum(self) -> i32 {
    let pair: (i32, i32) = self as (i32, i32);
    return pair.0 + pair.1;
  }
  fn AddTo(var self: Self, n: i32) -> i32 {
    (self as (i32, i32)).0 += n;
    return self.Sum();
  }
}
fn MakePair(x: i32, y: i32) -> (i32, i32) { return (x, y); }
fn AddTen(var pair: Pair) -> i32 {
  (pair as (i32, i32)).0 += 10;
  return pair.Sum();
}

fn MakeStruct(id: i32) -> {.id: i32} { return {.id = id}; }

// A class with a destructor that is passed by copy.
class Handle {
  adapt {.id: i32};
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-(self as {.id: i32}).id); }
  }
}
fn MakeHandle(id: i32) -> Handle { return MakeStruct(id) as Handle; }
fn Show(var handle: Handle) { Core.Print((handle as {.id: i32}).id); }
fn Take[T: Core.Destroy](var unused value: T) {}

fn Run() -> i32 {
  var pair: Pair = MakePair(1, 2) as Pair;
  Core.Print(AddTen(pair));
  Core.Print(pair.Sum());
  let value: Pair = pair;
  Core.Print(AddTen(value));
  Core.Print(value.AddTo(12));
  Show(MakeHandle(6));
  Take(MakeHandle(7));
  return 0;
}
