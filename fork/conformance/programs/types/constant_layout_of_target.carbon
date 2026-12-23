// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   3
//   7
//   9
//   3
//   4
//   5
//   6
//
// Constants whose class has an `i64` before a smaller field. The layout of a type
// depends on the target, where an `i64` is aligned to 8. There is no `import
// Cpp` here, because a file with it took the layout from Clang.

import Core library "io";

class Pair {
  var first: i64;
  var second: i32;
}

class Holder {
  var pair: Pair;
  var next: i32;
}

class Wide {
  var a: i32;
  var b: i64;
  var c: i128;
  var d: i32;
}

let holder: Holder = {.pair = {.first = 5, .second = 7}, .next = 9};

fn Run() -> i32 {
  var pairs: array(Pair, 3) =
      ({.first = 1, .second = 1}, {.first = 2, .second = 2}, {.first = 3, .second = 3});
  Core.Print(pairs[0].second);
  Core.Print(pairs[1].second);
  Core.Print(pairs[2].second);

  Core.Print(holder.pair.second);
  Core.Print(holder.next);

  var wides: array(Wide, 2) =
      ({.a = 1, .b = 2, .c = 0, .d = 3}, {.a = 4, .b = 5, .c = 0, .d = 6});
  Core.Print(wides[0].d);
  Core.Print(wides[1].a);
  Core.Print(wides[1].b as i32);
  Core.Print(wides[1].d);
  return 0;
}
