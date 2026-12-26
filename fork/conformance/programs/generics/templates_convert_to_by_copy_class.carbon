// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Integrated templates
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   -1
//   100
//   2
//   -2
//   101
//   3
//   -3
//   102
//   4
//   -4
//   103
//
// In a template, `n as Item` calls the `impl` of `Core.As` for the type of `n`.
// The object that it makes is destroyed once, also if it is passed by copy
// (docs/design/values.md, "Object destruction").

import Core library "io";

class Item {
  adapt (i32,);
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-((self as (i32,)).0)); }
  }
}
fn Make(n: i32) -> Item {
  Core.Print(n);
  return (n + 0,) as Item;
}
impl i32 as Core.As(Item) {
  fn Convert(self) -> Item { return Make(self); }
}

fn MakeVar[template T: Core.Copy](n: T) { var unused x: Item = n as Item; }
fn MakeLet[template T: Core.Copy](n: T) { let unused x: Item = n as Item; }
fn Discard[template T: Core.Copy](n: T) { n as Item; }
fn Destructure[template T: Core.Copy](n: T) {
  let (unused x: Item, unused y: i32) = (n as Item, 1);
}

fn Run() -> i32 {
  MakeVar(1 as i32);
  Core.Print(100);
  MakeLet(2 as i32);
  Core.Print(101);
  Discard(3 as i32);
  Core.Print(102);
  Destructure(4 as i32);
  Core.Print(103);
  return 0;
}
