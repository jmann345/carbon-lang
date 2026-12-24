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
// As `integer_width_with_padding`, with constants: the bytes of a constant object
// have the layout of its class, so each integer has the padding that makes its
// size a multiple of its alignment. How many bytes LLVM gives a wide integer
// depends on the target. There is no `import Cpp` here, because a file with it
// takes the target from Clang.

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

let derived: Derived = {.base = {.a = 96}, .next = 7};
let pair: (Core.Int(192), i32) = (192, 8);

fn Run() -> i32 {
  var all: array(Widths, 2) =
      ({.a = 0, .after_a = false, .b = 0, .after_b = 0, .c = 0, .after_c = 0,
        .d = 0, .after_d = 0, .e = 0, .after_e = 0},
       {.a = 24, .after_a = true, .b = 40, .after_b = 2, .c = 96, .after_c = 3,
        .d = 192, .after_d = 4, .e = 264, .after_e = 5});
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

  Core.Print(derived.a as i32);
  Core.Print(derived.next);

  Core.Print(pair.0 as i32);
  Core.Print(pair.1);

  var ones: array((Core.Int(264),), 2) = ((1,), (9,));
  Core.Print(ones[1].0 as i32);
  return 0;
}
