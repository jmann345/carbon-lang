// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   104
//   205
//   106
//   3446
//   5678
//   -8
//
// The outer and inner snapshots precede different writes. The large
// result goes into the nested field even though that destination comes
// before its snapshot in the type. Only the completed field is destroyed.

import Core library "io";

class Counter { var n: i32; }

class Wide {
  var a: i32;
  var b: i32;
  var c: i32;
  var d: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.d); } }
}

class Inner {
  var wide: Wide;
  var saved: i32;
}

class Row {
  var last: i32;
  var inner: Inner;
  var middle: i32;
  var first: i32;
}

fn Advance(ref t: Counter) -> i32 {
  t.n += 1;
  Core.Print(100 + t.n);
  return t.n;
}

fn Build(ref t: Counter) -> Wide {
  t.n += 1;
  Core.Print(200 + t.n);
  return {.a = t.n, .b = t.n + 1, .c = t.n + 2, .d = t.n + 3};
}

fn Run() -> i32 {
  var t: Counter = {.n = 3};
  var r: Row = {
    .first = t.n,
    .middle = Advance(ref t),
    .inner = {.saved = t.n, .wide = Build(ref t)},
    .last = Advance(ref t)
  };
  Core.Print(1000 * r.first + 100 * r.middle + 10 * r.inner.saved + r.last);
  Core.Print(1000 * r.inner.wide.a + 100 * r.inner.wide.b +
             10 * r.inner.wide.c + r.inner.wide.d);
  return 0;
}
