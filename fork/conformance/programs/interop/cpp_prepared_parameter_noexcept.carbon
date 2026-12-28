// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   116
//   16
//   1
//
// A nonthrowing call must also update and destroy one parameter object.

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
int Nx(Carbon::Ticket t) noexcept {
  t.id += 10;
  return t.id;
}
''';

fn Call() -> i32 {
  return Cpp.Nx(Make(6));
}

fn Run() -> i32 {
  Core.Print(Call());
  Core.Print(destroyed);
  return 0;
}
