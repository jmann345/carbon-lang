// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// COMPILE-ARGS: --cpp-exceptions=catch
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   13
//   2
//   11
//
// The second ticket is borrowed by const reference. Its presence cannot
// require a second object for the first ticket, which travels by value.
// Both live through Print and are destroyed in reverse order.

import Core library "io";
import Cpp inline '''c++
using Address = __UINTPTR_TYPE__;
static Address born[2];
inline void Born(int* _Nonnull p) noexcept {
  if (1 <= *p && *p <= 2) born[*p - 1] = reinterpret_cast<Address>(p);
}
inline int Slot(int* _Nonnull p) noexcept {
  for (int i = 0; i < 2; ++i) {
    if (reinterpret_cast<Address>(p) == born[i]) return i + 1;
  }
  return 0;
}
''';

class Ticket {
  var id: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) {
      Core.Print(if Cpp.Slot(&self.id) != 0 then self.id else -999);
    }
  }
}

fn Make(id: i32) -> Ticket {
  returned var t: Ticket = {.id = id};
  Cpp.Born(&t.id);
  return var;
}

inline Cpp '''c++
int Two(Carbon::Ticket a, const Carbon::Ticket& b) {
  if (Slot(&a.id) != 1 || Slot(&b.id) != 2) return -1;
  a.id += 10;
  return a.id + b.id;
}
''';

fn Run() -> i32 {
  Core.Print(Cpp.Two(Make(1), Make(2)));
  return 0;
}
