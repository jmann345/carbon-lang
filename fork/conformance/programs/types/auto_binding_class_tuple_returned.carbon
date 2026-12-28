// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//   3
//   7
//   3
//   9
//   2
//   10
//   66
//   103
//   102
//
// `auto` as the type of a `let` or `var` takes the type of the initializer
// (docs/design/README.md, "`auto`"): a class object initialized from a call,
// a tuple, a struct, a copy of another binding, a `returned var` and the
// patterns of `for` loops behave as
// they would with the type written out, and `c` and `d` are destroyed in
// reverse order at the end of the scope.

import Core library "io";

class C {
  var n: i32;
  fn Make(n: i32) -> C { return {.n = n}; }
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(100 + self.n); }
  }
}

fn Pair() -> (i32, bool) { return (7, true); }

fn Ten() -> i32 {
  returned var t: auto = 4 as i32;
  t = t + 6;
  return var;
}

fn Run() -> i32 {
  var c: auto = C.Make(1);
  c.n = 2;
  let d: auto = C.Make(3);
  let p: auto = Pair();
  var q: auto = p;
  q.0 = 9;
  let r: auto = c.n;
  var s: auto = {.a = r, .b = false};
  s.a = s.a + 1;
  Core.Print(c.n);
  Core.Print(d.n);
  Core.Print(p.0);
  Core.Print(s.a);
  Core.Print(q.0);
  Core.Print(r);
  Core.Print(Ten());
  var arr: array(i32, 3) = (1, 2, 3);
  var sum: i32 = 0;
  for (x: auto in arr) { sum = sum + x; }
  for (var y: auto in arr) { y = y * 10; sum = sum + y; }
  Core.Print(sum);
  return 0;
}
