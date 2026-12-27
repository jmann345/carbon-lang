// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// KNOWN-FAIL: OUTPUT-MISMATCH a call of an indirect function destroys a copy of the argument too
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1011
//   11
//   1
//
// No earlier C++ function takes a Ticket, so Clang emits the indirect function
// before the class is complete.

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
extern "C" int Impl(int* id) noexcept { *id += 10; return *id; }
extern "C" void* Pick() noexcept { return reinterpret_cast<void*>(&Impl); }
extern "C" int Take(Carbon::Ticket) noexcept __attribute__((ifunc("Pick")));
''';

fn Call() -> i32 { return Cpp.Take(Make(1)); }

fn Run() -> i32 {
  Core.Print(Call());
  Core.Print(destroyed);
  return 0;
}
