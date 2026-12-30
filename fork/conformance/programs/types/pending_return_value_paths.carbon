// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   -3
//   3883
//   8338
//
// Pair returns a struct from a terse body. The earlier return in Make
// contains a nested tuple and acquires its result type from the later
// returned variable. The branch-local object is destroyed before Show.

import Core library "io";

class Guard {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}

class Row {
  var pair: {.a: i32, .b: i32};
  var extra: (i32, i32);
}

fn Pair(x: i32, y: i32) => {.a = x, .b = y};

fn Make(x: i32, y: i32, first: bool) -> auto {
  if (first) {
    var unused guard: Guard = {.id = x};
    return {.pair = Pair(x, y), .extra = (y, x)};
  }
  returned var r: Row = {.pair = Pair(y, x), .extra = (x, y)};
  return var;
}

fn Show(r: Row) {
  Core.Print(1000 * r.pair.a + 100 * r.pair.b + 10 * r.extra.0 + r.extra.1);
}

fn Run() -> i32 {
  Show(Make(3, 8, true));
  Show(Make(3, 8, false));
  return 0;
}
