// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
//   6
//   7
//   8
//   1
//   2
//   3
//
// A constant object with a 96-bit integer before a smaller field, as a variable,
// as a `let` at file scope and in an array. The field is where the target has it,
// also in a file without `import Cpp`, for which Carbon makes the LLVM module.

import Core library "io";

class Wide {
  var a: Core.Int(96);
  var b: i32;
}

let global: Wide = {.a = 7, .b = 8};

fn Run() -> i32 {
  var local: Wide = {.a = 5, .b = 6};
  Core.Print(local.a as i32);
  Core.Print(local.b);
  Core.Print(global.a as i32);
  Core.Print(global.b);
  var elements: array(Wide, 3) =
      ({.a = 0, .b = 1}, {.a = 0, .b = 2}, {.a = 0, .b = 3});
  for (i: i32 in Core.Range(3)) { Core.Print(elements[i].b); }
  return 0;
}
