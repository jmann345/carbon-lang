// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Integrated templates
// KNOWN-FAIL: OUTPUT-MISMATCH temporaries in expanded arguments of a selected call survive the end of the binding
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1121
//   1222
//   1323
//   1606
//   -23
//   -13
//   -22
//   -12
//   -21
//   -11
//   0
//   0
//   0
//   1424
//   1202
//   9002
//   -24
//   -14
//   0
//   1000
//   9000
//   0
//
// The two objects of each argument must stay alive through Collect and
// until the let binding ends. A return in the next expansion ends the same
// scope. Repeat with the entire call skipped, then one and zero arguments.

import Core library "io";

var live: i32 = 0;

class Item {
  var id: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) {
      Core.Print(-self.id);
      live -= 1;
    }
  }
}

class Maker {
  fn Make(id: i32) -> Item {
    live += 1;
    return {.id = id};
  }
}

fn Encode(x: Item, y: Item) -> i32 { return 100 * x.id + y.id; }

fn Collect(... each v: i32) -> i32 {
  ... Core.Print(each v);
  return 10 + live;
}

fn Use[template T: type](unused maker: T, take: bool, ... each n: i32) {
  let count: i32 =
      if take then Collect(
          ... (Encode(T.Make(10 + each n), T.Make(20 + each n)) as i32))
      else 0;
  Core.Print(100 * count + live);
  ... if (each n == 2) { return; }
  Core.Print(9000 + live);
}

fn Run() -> i32 {
  let maker: Maker = {};
  Use(maker, true, 1, 2, 3);
  Core.Print(live);
  Use(maker, false, 1, 2, 3);
  Core.Print(live);
  Use(maker, true, 4);
  Core.Print(live);
  Use(maker, true);
  Core.Print(live);
  return 0;
}
