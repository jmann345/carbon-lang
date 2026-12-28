// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   38119
//   2
//   157
//
// On x86-64 SysV, Pair splits into two operands and Block travels byval.
// Only the two Tickets must arrive at their original addresses.

import Core library "io";
import Cpp inline '''c++
struct Pair { long a, b; };
struct Block { long c, d, e; };
inline Pair First() noexcept { return {2, 3}; }
inline Block Second() noexcept { return {5, 7, 11}; }
static int* origins[2];
inline void Born(int* _Nonnull p) noexcept { origins[*p - 1] = p; }
''';

var drops: i32 = 0;
var total: i32 = 0;

class Ticket {
  var id: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) {
      drops += 1;
      total += self.id;
    }
  }
}

fn Make(n: i32) -> Ticket {
  returned var t: Ticket = {.id = n};
  Cpp.Born(&t.id);
  return var;
}

inline Cpp '''c++
[[gnu::noinline]] int Join(Pair p, Carbon::Ticket x, Block b,
                           Carbon::Ticket y) noexcept {
  if (&x.id != origins[0] || &y.id != origins[1]) return -1;
  x.id += p.a + 10 * p.b + b.c;
  y.id += b.d + 10 * b.e;
  return 1000 * x.id + y.id;
}
''';

fn Call() -> i32 {
  return Cpp.Join(Cpp.First(), Make(1), Cpp.Second(), Make(2));
}

fn Run() -> i32 {
  Core.Print(Call());
  Core.Print(drops);
  Core.Print(total);
  return 0;
}
