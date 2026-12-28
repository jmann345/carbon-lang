// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   45
//   1
//   145
//   1
//
// The callee adds 100 to its result only for the original address. Each
// destructor reports its final data and whether it runs on the parameter.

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
  var p1: i32;
  var p2: i32;
  var p3: i32;
  var p4: i32;
  var tail: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) {
      Core.Print(self.id + self.tail);
      Core.Print(Cpp.IsParameter(&self.id));
      destroyed += 1;
    }
  }
}

fn Make() -> Ticket {
  returned var t: Ticket = {
      .id = 5, .p1 = 6, .p2 = 7, .p3 = 8, .p4 = 9, .tail = 10};
  Cpp.Born(&t.id);
  return var;
}

inline Cpp '''c++
static_assert(sizeof(Carbon::Ticket) == 24);
namespace Dispatch {
int Take(int) { return -1; }
__attribute__((noinline)) int Take(Carbon::Ticket t) noexcept {
  parameter = reinterpret_cast<Address>(&t.id);
  t.id += 10;
  t.tail += 20;
  return t.id + t.tail + (parameter == origin ? 100 : 0);
}
}  // namespace Dispatch
''';

fn Fresh() -> i32 { return Cpp.Dispatch.Take(Make()); }

fn Run() -> i32 {
  Core.Print(Fresh());
  Core.Print(destroyed);
  return 0;
}
