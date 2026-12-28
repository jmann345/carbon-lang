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
//   5
//
// The immutable binding is passed directly. Check its address through
// the native const reference. Report a changed address by negating the
// value printed by the destructor.

import Core library "io";
import Cpp inline '''c++
using Address = __UINTPTR_TYPE__;
static Address source, parameter, seen;
inline void Born(int* _Nonnull p) noexcept {
  if (*p == 5) source = reinterpret_cast<Address>(p);
  if (*p == 2) parameter = reinterpret_cast<Address>(p);
}
inline int Observe(int* _Nonnull p) noexcept {
  if (*p != 5 && seen != parameter) return -*p;
  auto expected = *p == 5 ? source : parameter;
  return reinterpret_cast<Address>(p) == expected ? *p : -*p;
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
[[gnu::noinline]] long F(const Carbon::Ticket& a, Carbon::Ticket b) {
  if (reinterpret_cast<Address>(&a.id) != source || source == parameter) {
    return -2;
  }
  seen = reinterpret_cast<Address>(&b.id);
  b.id += 10;
  return a.id + b.id;
}
''';

fn Run() -> i32 {
  let a: Ticket = Make(5);
  Core.Print(Cpp.F(a, Make(2)) as i32);
  return 0;
}
