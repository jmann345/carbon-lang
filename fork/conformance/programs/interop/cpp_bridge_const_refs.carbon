// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// COMPILE-ARGS: --cpp-exceptions=catch
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   11
//   6
//   1
//   5
//   9
//
// Const references use the Carbon value convention. They should not
// force either fresh Ticket into a separate parameter object.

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
[[gnu::noinline]] long SignedValue(const int& left, Carbon::Ticket a,
                                  const int& right, Carbon::Ticket b) {
  if (Slot(&a.id) != 1 || Slot(&b.id) != 2) return 0;
  a.id += left;
  b.id += right;
  return -((1L << 48) + 100L * a.id + b.id);
}
''';

fn Signed(ref left: i32, ref right: i32) -> i64 {
  return Cpp.SignedValue(left, Make(1), right, Make(2));
}

fn Run() -> i32 {
  var left: i32 = 5;
  var right: i32 = 9;
  let result: i64 = Signed(ref left, ref right);
  Core.Print(if result == -281474976711267 then 1 else 0);
  Core.Print(left);
  Core.Print(right);
  return 0;
}
