// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   15
//   1
//   5
//   5
//   0
//   15
//   2
//   15
//   1
//   115
//   1
//
// The callee adds 100 to its result only for the original address. Each
// destructor reports its final data and whether it runs on the parameter.
// The first call copies a named Ticket. The second call to the same
// specialization initializes its parameter directly.

import Core library "io";
import Cpp inline '''c++
using Address = __UINTPTR_TYPE__;
static Address origin, parameter;
inline void Born(int* p) { origin = reinterpret_cast<Address>(p); }
inline int IsParameter(int* p) {
  return reinterpret_cast<Address>(p) == parameter;
}
''';

var destroyed: i32 = 0;

class Ticket {
  var id: i32;
  impl as Core.Copy { fn Op(self) -> Self { return {.id = self.id}; } }
  impl as Core.DestroyImpl {
    fn Op(ref self) {
      Core.Print(self.id);
      Core.Print(Cpp.IsParameter(&self.id));
      destroyed += 1;
    }
  }
}

fn Make() -> Ticket {
  returned var t: Ticket = {.id = 5};
  Cpp.Born(&t.id);
  return var;
}

inline Cpp '''c++
static_assert(sizeof(Carbon::Ticket) == 4);
template <typename T>
__attribute__((noinline)) int Take(T t) noexcept {
  parameter = reinterpret_cast<Address>(&t.id);
  t.id += 10;
  return t.id + (parameter == origin ? 100 : 0);
}
''';

fn Named() -> i32 {
  var t: Ticket = Make();
  let result: i32 = Cpp.Take(t);
  Core.Print(t.id);
  return result;
}

fn Fresh() -> i32 { return Cpp.Take(Make()); }

fn Run() -> i32 {
  Core.Print(Named());
  Core.Print(destroyed);
  destroyed = 0;
  Core.Print(Fresh());
  Core.Print(destroyed);
  return 0;
}
