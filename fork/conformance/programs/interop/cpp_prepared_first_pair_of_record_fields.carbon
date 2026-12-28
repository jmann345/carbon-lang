// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   46
//   104
//   106
//   2
//   89
//   108
//   109
//   2
//
// Both arguments of the first call have the same nested class type. The
// second call uses the same type after constructor lookup. In both calls
// each Part must see its own update. Sort the observations to avoid relying
// on the order of parameter destruction.

import Core library "io";
import Cpp;

var drops: i32 = 0;
var first: i32 = 0;
var second: i32 = 0;

class Part {
  var id: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) {
      if (drops == 0) {
        first = 100 + self.id;
      } else {
        second = 100 + self.id;
      }
      drops += 1;
    }
  }
}

class Ticket { var part: Part; }

fn Make(n: i32) -> Ticket {
  returned var t: Ticket = {.part = {.id = n}};
  return var;
}

inline Cpp '''c++
int TakeTwo(Carbon::Ticket a, Carbon::Ticket b) noexcept {
  a.part.id += 1;
  b.part.id += 2;
  return 10 * a.part.id + b.part.id;
}
''';

fn Report(result: i32) {
  Core.Print(result);
  Core.Print(if first < second then first else second);
  Core.Print(if first < second then second else first);
  Core.Print(drops);
  drops = 0;
  first = 0;
  second = 0;
}

fn Call(x: i32, y: i32) -> i32 {
  return Cpp.TakeTwo(Make(x), Make(y));
}

// Use a second source call so overload resolution sees the constructors
// declared during the first lookup.
fn CallAgain() -> i32 {
  return Cpp.TakeTwo(Make(7), Make(7));
}

fn Run() {
  let a: i32 = Call(3, 4);
  Report(a);
  let b: i32 = CallAgain();
  Report(b);
}
