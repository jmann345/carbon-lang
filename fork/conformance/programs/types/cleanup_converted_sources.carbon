// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// KNOWN-FAIL: OUTPUT-MISMATCH a nested conversion omits the destructors of its two source adapters
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   102
//   101
//   3
//   1
//   2
//   9
//   -2
//   -1
//   -3
//   -101
//   -102
//
// Source adapters 102 and 101 are evaluated in written order. After
// object 3, the two conversions construct 1 and 2 in field order. The
// completed argument dies before 3 and both sources outlive it.

import Core library "io";

class Object {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}
fn Make(id: i32) -> Object {
  Core.Print(id);
  return {.id = id};
}
fn Read(unused x: Object, k: i32) -> i32 { return k; }

class Source {
  adapt (i32, i32);
  impl as Core.DestroyImpl {
    fn Op(ref self) {
      let pair: (i32, i32) = self as (i32, i32);
      Core.Print(-(100 + pair.0));
    }
  }
}
fn MakePair(id: i32) -> (i32, i32) { return (id, 0); }
fn MakeSource(id: i32) -> Source {
  Core.Print(100 + id);
  return MakePair(id) as Source;
}
impl Source as Core.ImplicitAs(Object) {
  fn Convert(self) -> Object {
    let pair: (i32, i32) = self as (i32, i32);
    return Make(pair.0);
  }
}

class Pair { var first: Object; var second: Object; }
class Holder { var pair: Pair; var tag: i32; }
fn Use(var unused h: Holder, unused k: i32) { Core.Print(9); }

fn Run() -> i32 {
  Use({.pair = {.second = MakeSource(2), .first = MakeSource(1)}, .tag = 5},
      Read(Make(3), 7));
  return 0;
}
