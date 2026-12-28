// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   15
//   1
//   5
//   7
//   0
//   15
//   2
//   15
//   1
//   115
//   1
//
// A C++ factory result bound to a mutable variable survives a by-value call.
// Passing the result directly instead gives Take the original result slot.
// Only that call receives the 100-point address bonus.

import Core library "io";
import Cpp inline '''c++
using Address = __UINTPTR_TYPE__;
static Address origin, parameter;
inline void Born(int* _Nonnull p) noexcept {
  origin = reinterpret_cast<Address>(p);
}
inline int IsParameter(int* _Nonnull p) noexcept {
  return reinterpret_cast<Address>(p) == parameter;
}
''';

var drops: i32 = 0;

class Ticket {
  var id: i32;
  impl as Core.Copy { fn Op(self) -> Self { return {.id = self.id}; } }
  impl as Core.DestroyImpl {
    fn Op(ref self) {
      Core.Print(self.id);
      Core.Print(Cpp.IsParameter(&self.id));
      drops += 1;
    }
  }
}

fn Make(n: i32) -> Ticket {
  returned var t: Ticket = {.id = n};
  Cpp.Born(&t.id);
  return var;
}

inline Cpp '''c++
Carbon::Ticket CMake(int n) noexcept { return Carbon::Make(n); }

[[gnu::noinline]] int Take(Carbon::Ticket t) noexcept {
  parameter = reinterpret_cast<Address>(&t.id);
  t.id += 10;
  return t.id + (parameter == origin ? 100 : 0);
}
''';

fn Named() -> i32 {
  var t: Ticket = Cpp.CMake(4);
  t.id += 1;
  let result: i32 = Cpp.Take(t);
  Core.Print(t.id);
  t.id += 2;
  return result;
}

fn Fresh() -> i32 { return Cpp.Take(Cpp.CMake(5)); }

fn Run() -> i32 {
  Core.Print(Named());
  Core.Print(drops);
  drops = 0;
  Core.Print(Fresh());
  Core.Print(drops);
  return 0;
}
