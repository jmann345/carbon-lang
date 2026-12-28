// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   63
//   3
//   1
//
// Equal folded literals need distinct mutable slots. The C++ factory must
// write the third parameter directly. Match the three destructors to the
// parameter addresses and final values independently of destruction order.

import Core library "io";
import Cpp inline '''c++
using Address = __UINTPTR_TYPE__;
static Address origin;
static Address parameter[3];
static int factories, entries, drops, mask;
static bool valid = true;

inline void Born(int* _Nonnull p) noexcept {
  ++factories;
  origin = reinterpret_cast<Address>(p);
}

inline void Observe(int* _Nonnull p) noexcept {
  ++drops;
  for (int i = 0; i < 3; ++i) {
    if (reinterpret_cast<Address>(p) == parameter[i]) {
      valid &= !(mask & (1 << i)) && *p == 11 + 10 * i;
      mask |= 1 << i;
      return;
    }
  }
  valid = false;
}

inline int Drops() noexcept { return drops; }
inline int Correct() noexcept {
  return valid && factories == 1 && entries == 1 && mask == 7;
}
''';

class Ticket {
  var id: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Cpp.Observe(&self.id); }
  }
}

fn Make(n: i32) -> Ticket {
  returned var t: Ticket = {.id = n};
  Cpp.Born(&t.id);
  return var;
}

inline Cpp '''c++
Carbon::Ticket CMake(int n) noexcept { return Carbon::Make(n); }

[[gnu::noinline]] int Take(Carbon::Ticket a, Carbon::Ticket b,
                           Carbon::Ticket c) noexcept {
  ++entries;
  parameter[0] = reinterpret_cast<Address>(&a.id);
  parameter[1] = reinterpret_cast<Address>(&b.id);
  parameter[2] = reinterpret_cast<Address>(&c.id);
  valid &= drops == 0 && factories == 1 && origin == parameter[2] &&
           &a != &b && &a != &c && &b != &c;
  a.id += 10;
  b.id += 20;
  c.id += 30;
  return a.id + b.id + c.id;
}
''';

fn Call() -> i32 {
  return Cpp.Take({.id = 1} as Ticket, {.id = 1} as Ticket, Cpp.CMake(1));
}

fn Run() -> i32 {
  Core.Print(Call());
  Core.Print(Cpp.Drops());
  Core.Print(Cpp.Correct());
  return 0;
}
