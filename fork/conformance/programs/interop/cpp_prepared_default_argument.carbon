// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// KNOWN-FAIL: OUTPUT-MISMATCH the default argument sends the ticket through a copy
// COMPILE-ARGS: --cpp-exceptions=catch
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   19
//   12
//   17
//   12
//
// Supplying the second argument and taking its default must both leave
// the first argument in the storage initialized by Make.

import Core library "io";
import Cpp inline '''c++
using Address = __UINTPTR_TYPE__;
static Address born;
inline void Born(int* _Nonnull p) noexcept {
  born = reinterpret_cast<Address>(p);
}
inline int Observe(int* _Nonnull p) noexcept {
  return reinterpret_cast<Address>(p) == born ? *p : -999;
}
''';

class Ticket {
  var id: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(Cpp.Observe(&self.id)); }
  }
}

fn Make(id: i32) -> Ticket {
  returned var t: Ticket = {.id = id};
  Cpp.Born(&t.id);
  return var;
}

inline Cpp '''c++
[[gnu::noinline]] int F(Carbon::Ticket t, int n = 5) {
  if (Observe(&t.id) != 2) return -1;
  t.id += 10;
  return t.id + n;
}
''';

fn Run() -> i32 {
  let n: i32 = 7;
  Core.Print(Cpp.F(Make(2), n));
  Core.Print(Cpp.F(Make(2)));
  return 0;
}
