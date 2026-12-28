// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// KNOWN-FAIL: OUTPUT-MISMATCH a reference to a temporary field causes the ticket argument to be copied
// COMPILE-ARGS: --cpp-exceptions=catch
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   17
//   12
//   5
//
// The first temporary owns the field borrowed by F. It lives through
// Print and is destroyed after the second, directly initialized ticket.

import Core library "io";
import Cpp inline '''c++
using Address = __UINTPTR_TYPE__;
static Address owner, parameter;
static bool alive;
inline void Born(int* _Nonnull p) noexcept {
  if (*p == 5) {
    owner = reinterpret_cast<Address>(p);
    alive = true;
  } else {
    parameter = reinterpret_cast<Address>(p);
  }
}
inline int Drop(int* _Nonnull p) noexcept {
  auto address = reinterpret_cast<Address>(p);
  if (address == owner) alive = false;
  return address == owner || address == parameter ? *p : -999;
}
''';

class Ticket {
  var id: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(Cpp.Drop(&self.id)); }
  }
}

fn Make(id: i32) -> Ticket {
  returned var t: Ticket = {.id = id};
  Cpp.Born(&t.id);
  return var;
}

inline Cpp '''c++
[[gnu::noinline]] int F(const int& a, Carbon::Ticket b) {
  if (!alive || reinterpret_cast<Address>(&b.id) != parameter) return -1;
  b.id += 10;
  return a + b.id;
}
''';

fn Run() -> i32 {
  Core.Print(Cpp.F(Make(5).id, Make(2)));
  return 0;
}
