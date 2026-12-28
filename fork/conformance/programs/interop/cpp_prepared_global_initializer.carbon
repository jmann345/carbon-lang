// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// KNOWN-FAIL: OUTPUT-MISMATCH the file-scope initializer passes a copy of the ticket to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   14
//   16
//
// Take must see the address saved in Make, both at file scope and in Run.
// A different address returns -1. The test makes no assumption about the
// destruction of objects with static storage.

import Core library "io";
import Cpp inline '''c++
using Address = __UINTPTR_TYPE__;
static Address born;
inline void Born(int* _Nonnull p) noexcept {
  born = reinterpret_cast<Address>(p);
}
''';

class Ticket {
  var id: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) {}
  }
}

fn Make(n: i32) -> Ticket {
  returned var t: Ticket = {.id = n};
  Cpp.Born(&t.id);
  return var;
}

inline Cpp '''c++
[[gnu::noinline]] int Take(Carbon::Ticket t) noexcept {
  if (reinterpret_cast<Address>(&t.id) != born) return -1;
  t.id += 10;
  return t.id;
}
''';

var result: i32 = Cpp.Take(Make(4));

fn Run() -> i32 {
  Core.Print(result);
  Core.Print(Cpp.Take(Make(6)));
  return 0;
}
