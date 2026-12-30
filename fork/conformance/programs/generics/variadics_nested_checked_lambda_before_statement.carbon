// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Definition-checked variadics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   701
//   -7
//   90
//   600
//   90
//   8
//   701
//   -8
//   90
//   80
//   81
//
// The lambda is defined before the expansion and called once per item.
// The local checked function receives the value as a parameter.
// Show sees one live object on the taken path. The next statement
// sees none. A zero argument skips Make and an empty pack skips all calls.

import Core library "io";

var live: i32 = 0;

class Ticket {
  var id: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) {
      live -= 1;
      Core.Print(-self.id);
    }
  }
}

fn Make(id: i32) -> Ticket {
  live += 1;
  Core.Print(id);
  return {.id = id};
}

fn Test(t: Ticket) -> bool { return t.id > 0; }

fn Show(taken: bool) {
  if (taken) { Core.Print(700 + live); } else { Core.Print(600 + live); }
}

interface HasId {
  fn Get(self) -> i32;
}

impl i32 as HasId {
  fn Get(self) -> i32 { return self; }
}

fn Pack(... each id: i32) {
  let invoke: auto = fn (n: i32) {
    fn Inner[T: HasId](x: T) {
      let v: i32 = x.(HasId.Get)();
      Show((v > 0) and Test(Make(v)));
      Core.Print(90 + live);
    }
    Inner(n);
  };
  ... invoke(each id);
}

fn Run() {
  Pack(7, 0, 8);
  Core.Print(80 + live);
  Pack();
  Core.Print(81 + live);
}
