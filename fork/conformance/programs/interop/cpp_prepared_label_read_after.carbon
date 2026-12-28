// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1001
//   11
//   1

// The same LLVM function type can also describe an indirect argument
// whose lifetime ends at the callee's return.

import Core library "io";
import Cpp;

var destroyed: i32 = 0;

class Ticket {
  var id: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(1000 + self.id); destroyed += 1; }
  }
}

fn Make(n: i32) -> Ticket {
  returned var t: Ticket = {.id = n};
  return var;
}

inline Cpp '''c++
extern "C" int Take(Carbon::Ticket) noexcept;
''';
fn Call() -> i32 { return Cpp.Take(Make(1)); }

inline Cpp '''c++
struct Plain { int id; Plain(const Plain& o) noexcept : id(o.id) {} };
int Other(Plain p) noexcept __asm__("Take");
int Other(Plain p) noexcept { return p.id + 10; }
''';

fn Run() -> i32 {
  Core.Print(Call());
  Core.Print(destroyed);
  return 0;
}
