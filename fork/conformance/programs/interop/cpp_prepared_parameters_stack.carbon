// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   144
//   133
//   122
//   111
//   110
//   4
//
// Integers alternate with four separate objects across the register limit.
// The destructors observe each update in reverse order of construction.

import Core library "io";
import Cpp;

var destroyed: i32 = 0;

class Ticket {
  var id: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) {
      Core.Print(100 + self.id);
      destroyed += 1;
    }
  }
}

fn Make(n: i32) -> Ticket { return {.id = n}; }

inline Cpp '''c++
int Update(int a, Carbon::Ticket one, int b, Carbon::Ticket two, int c,
           Carbon::Ticket three, int d, Carbon::Ticket four) noexcept {
  one.id += a;
  two.id += b;
  three.id += c;
  four.id += d;
  return one.id + two.id + three.id + four.id;
}
''';

fn Call() -> i32 {
  return Cpp.Update(10, Make(1), 20, Make(2), 30, Make(3), 40, Make(4));
}

fn Run() -> i32 {
  Core.Print(Call());
  Core.Print(destroyed);
  return 0;
}
