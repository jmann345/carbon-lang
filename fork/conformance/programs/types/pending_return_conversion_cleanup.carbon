// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   1
//   101
//   2
//   -2
//   -1
//   -3
//   12
//   3
//   1
//   101
//   2
//   -2
//   -1
//   -3
//   12
//
// Converting the first source prints 101 before the second is made.
// Their lifetimes end in reverse order, followed by the local object.
// A later returned variable determines the result type of Deduced.

import Core library "io";

class Source {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}

fn Make(id: i32) -> Source {
  Core.Print(id);
  return {.id = id};
}

impl Source as Core.ImplicitAs(i32) {
  fn Convert(self) -> i32 {
    Core.Print(100 + self.id);
    return self.id;
  }
}

fn Read(s: Source) -> i32 { return s.id; }

fn Explicit() -> (i32, i32) {
  var unused guard: Source = Make(3);
  return (Make(1), Read(Make(2)));
}

fn Deduced(early: bool) -> auto {
  if (early) {
    var unused guard: Source = Make(3);
    return (Make(1), Read(Make(2)));
  }
  returned var p: (i32, i32) = (0, 0);
  return var;
}

fn Show(pair: (i32, i32)) { Core.Print(10 * pair.0 + pair.1); }

fn Run() -> i32 {
  Show(Explicit());
  Show(Deduced(true));
  return 0;
}
