// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// KNOWN-FAIL: OUTPUT-MISMATCH a value bound to a const reference leaves a second copy of the by-value argument
// COMPILE-ARGS: --cpp-exceptions=catch
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   17
//   12
//   17
//   12
//
// An integer literal and an immutable binding both supply a const
// reference. Each fresh Ticket must stay at the address Make recorded.
// A negative number reports an address mismatch.

import Core library "io";
import Cpp inline '''c++
using Address = __UINTPTR_TYPE__;
static Address parameter, seen;
inline void Born(int* _Nonnull p) noexcept {
  if (*p == 2) parameter = reinterpret_cast<Address>(p);
}
inline int Observe(int* _Nonnull p) noexcept {
  return seen == parameter && reinterpret_cast<Address>(p) == parameter
             ? *p
             : -*p;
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
[[gnu::noinline]] long F(const int& a, Carbon::Ticket b) {
  seen = reinterpret_cast<Address>(&b.id);
  b.id += 10;
  return a + b.id;
}
''';

fn Run() -> i32 {
  Core.Print(Cpp.F(5, Make(2)) as i32);
  let a: i32 = 5;
  Core.Print(Cpp.F(a, Make(2)) as i32);
  return 0;
}
