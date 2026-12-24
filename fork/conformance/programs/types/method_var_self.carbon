// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   101
//   1101
//   -1101
//   1000
//   101
//   102
//   -102
//   1001
//   101
//   106
//   -101
//   1002
//   2
//   1002
//   -1002
//   1003
//   101
//   -101
//   1004
//   101
//   1101
//   -1101
//   1005
//   5
//   1005
//   5
//   -1
//
// docs/design/pattern_matching.md, "Name binding patterns": `self` can stand in a
// `var` pattern, and if its type is omitted, "it defaults to `Self`". The method
// gets an object of its own, a copy of the one that it is called on, which it can
// change, and which is destroyed after the call.

import Core library "io";

interface Bumps { fn IBump(var self) -> i32; }

class Object {
  var id: i32;
  impl as Core.Copy {
    fn Op(self) -> Self {
      Core.Print(self.id + 100);
      return {.id = self.id + 100};
    }
  }
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }

  fn Bump(var self) -> i32 {
    self.id += 1000;
    return self.id;
  }
  fn Outside(var self) -> i32;
  fn Add[T: type](var self, unused t: T, k: i32) -> i32 { return self.id + k; }
  fn Nothing(var unused self) {}
  impl as Bumps {
    fn IBump(var self) -> i32 {
      self.id += 1000;
      return self.id;
    }
  }
}
fn Object.Outside(var self) -> i32 {
  self.id += 1;
  return self.id;
}
fn Make(id: i32) -> Object {
  Core.Print(id);
  return {.id = id};
}

fn CallGeneric[T: Bumps & Core.Copy & Core.Destroy](p: T*) { Core.Print(p->(Bumps.IBump)()); }

fn Same(n: i32) -> i32 { return n; }

// A class that is passed by copy.
class Number {
  adapt i32;
  impl as Core.Copy { fn Op(self) -> Self { return Same(self as i32) as Number; } }
  fn Bump(var self) -> i32 {
    self = Same((self as i32) + 1000) as Number;
    return self as i32;
  }
}

fn Run() -> i32 {
  var object: Object = {.id = 1};
  Core.Print(object.Bump());
  Core.Print(1000);
  Core.Print(object.Outside());
  Core.Print(1001);
  Core.Print(object.Add(true, 5));
  Core.Print(1002);
  // The object that a call through the interface is made on is the temporary.
  Core.Print(Make(2).(Bumps.IBump)());
  Core.Print(1003);
  object.Nothing();
  Core.Print(1004);
  CallGeneric(&object);
  Core.Print(1005);
  var number: Number = Same(5) as Number;
  Core.Print(number as i32);
  Core.Print(number.Bump());
  Core.Print(number as i32);
  return 0;
}
