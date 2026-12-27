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
// The ifunc attribute appears before the Carbon call. The chosen function
// updates the one object that the caller must destroy.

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
extern "C" int Impl(Carbon::Ticket t) noexcept {
  t.id += 10;
  return t.id;
}
extern "C" auto ResolveTake() noexcept -> decltype(&Impl) { return &Impl; }
extern "C" int Take(Carbon::Ticket) noexcept;
''';

inline Cpp '''c++
extern "C" int Take(Carbon::Ticket) noexcept
    __attribute__((ifunc("ResolveTake")));
''';

fn Call() -> i32 { return Cpp.Take(Make(1)); }

fn Run() -> i32 {
  Core.Print(Call());
  Core.Print(destroyed);
  return 0;
}
