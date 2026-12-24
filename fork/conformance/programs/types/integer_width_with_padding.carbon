// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   24
//   1
//   40
//   2
//   96
//   3
//   192
//   4
//   264
//   5
//   96
//   7
//   192
//   8
//   9
//
// An integer whose width is not a power of two takes more bytes than its bits
// need, because its size is a multiple of its alignment. The next field, element
// or member of a derived class starts after that.

import Core library "io";

class Widths {
  var a: i24;
  var after_a: bool;
  var b: i40;
  var after_b: i8;
  var c: Core.Int(96);
  var after_c: i32;
  var d: Core.Int(192);
  var after_d: i64;
  var e: Core.Int(264);
  var after_e: i32;
}

base class Base { var a: Core.Int(96); }
class Derived {
  extend base: Base;
  var next: i32;
}

fn Make(n: i32) -> Widths {
  return {.a = (n + 24) as i24, .after_a = true,
          .b = n + 40, .after_b = 2,
          .c = n + 96, .after_c = n + 3,
          .d = n + 192, .after_d = n + 4,
          .e = n + 264, .after_e = n + 5};
}

fn MakeDerived(n: i32) -> Derived {
  return {.base = {.a = n + 96}, .next = n + 7};
}
fn MakePair(n: i32) -> (Core.Int(192), i32) { return (n + 192, n + 8); }
fn MakeOne(n: i32) -> (Core.Int(264),) { return (n,); }

fn Run() -> i32 {
  var all: array(Widths, 2) = (Make(100), Make(0));
  Core.Print(all[1].a as i32);
  if (all[1].after_a) { Core.Print(1); }
  Core.Print(all[1].b as i32);
  Core.Print(all[1].after_b as i32);
  Core.Print(all[1].c as i32);
  Core.Print(all[1].after_c);
  Core.Print(all[1].d as i32);
  Core.Print(all[1].after_d as i32);
  Core.Print(all[1].e as i32);
  Core.Print(all[1].after_e);

  var derived: Derived = MakeDerived(0);
  Core.Print(derived.a as i32);
  Core.Print(derived.next);

  var pairs: array((Core.Int(192), i32), 2) = (MakePair(1), MakePair(0));
  Core.Print(pairs[1].0 as i32);
  Core.Print(pairs[1].1);

  var ones: array((Core.Int(264),), 2) = (MakeOne(1), MakeOne(9));
  Core.Print(ones[1].0 as i32);
  return 0;
}
