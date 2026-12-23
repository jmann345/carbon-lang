// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   96
//   1
//   192
//   2
//   96
//   3
//   192
//   4
//
// The layout of a class with wide integers, as in `integer_width_constants` and
// `integer_width_with_padding`, in a file that Clang makes the LLVM module for.

import Core library "io";
import Cpp;

class Wide {
  var a: Core.Int(96);
  var after_a: i32;
  var b: Core.Int(192);
  var after_b: i64;
}

let constant: Wide = {.a = 96, .after_a = 1, .b = 192, .after_b = 2};

fn Make(n: i32) -> Wide {
  return {.a = n + 96, .after_a = n + 3, .b = n + 192, .after_b = n + 4};
}

fn Print(w: Wide) {
  Core.Print(w.a as i32);
  Core.Print(w.after_a);
  Core.Print(w.b as i32);
  Core.Print(w.after_b as i32);
}

fn Run() -> i32 {
  Print(constant);
  Print(Make(0));
  return 0;
}
