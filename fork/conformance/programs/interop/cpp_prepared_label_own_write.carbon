// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// COMPILE-ARGS: --optimize=speed
// KNOWN-FAIL: OUTPUT-MISMATCH dead_on_return hides the write from the destructor
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1023
//   23
//   1
//
// Retain the address of Other before defining Take. Only Take is called.

import Core library "io";
import Cpp;

var destroyed: i32 = 0;

class Ticket {
  var id: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) {
      Core.Print(1000 + self.id);
      destroyed += 1;
    }
  }
}

fn Make(n: i32) -> Ticket {
  returned var t: Ticket = {.id = n};
  return var;
}

inline Cpp '''c++
struct Plain {
  int id;
  Plain(const Plain& src) noexcept : id(src.id) {}
};
int Other(Plain) noexcept __asm__("Take");
[[gnu::used]] static auto* const keep = &Other;
extern "C" int Take(Carbon::Ticket t) noexcept { t.id += 20; return t.id; }
''';

fn Call() -> i32 { return Cpp.Take(Make(3)); }

fn Run() -> i32 {
  Core.Print(Call());
  Core.Print(destroyed);
  return 0;
}
