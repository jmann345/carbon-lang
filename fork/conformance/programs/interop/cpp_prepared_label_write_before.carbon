// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// COMPILE-ARGS: --optimize=speed
// KNOWN-FAIL: OUTPUT-MISMATCH dead_on_return hides the write from the destructor
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1011
//   11
//   1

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
struct Plain { int id; Plain(const Plain& o) noexcept : id(o.id) {} };
int Other(Plain p) noexcept __asm__("Take");
int Other(Plain p) noexcept { p.id += 10; return p.id; }
extern "C" int Take(Carbon::Ticket) noexcept;
''';
fn Call() -> i32 { return Cpp.Take(Make(1)); }

fn Run() -> i32 {
  Core.Print(Call());
  Core.Print(destroyed);
  return 0;
}
