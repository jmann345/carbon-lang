// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   -11
//   1011
//   -12
//   1012
//   2003
//   -113
//   113
//   3
//   -3
//
// Take awards 1000 for receiving the factory's own result address. The
// named source keeps its address and value. Its copy prints 2003, and
// each destructor prints the negative of its object's final value.

import Core library "io";
import Cpp inline '''c++
using Address = __UINTPTR_TYPE__;
inline Address origin;
inline void Born(int* _Nonnull p) noexcept {
  origin = reinterpret_cast<Address>(p);
}
''';

class Ticket {
  var id: i32;
  impl as Core.Copy {
    fn Op(self) -> Self {
      Core.Print(2000 + self.id);
      return {.id = self.id + 100};
    }
  }
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-self.id); }
  }
}

fn Make(n: i32) -> Ticket {
  returned var t: Ticket = {.id = n};
  Cpp.Born(&t.id);
  return var;
}

inline Cpp '''c++
int Take(Carbon::Ticket t) noexcept {
  const auto parameter = reinterpret_cast<Address>(&t.id);
  t.id += 10;
  return t.id + (parameter == origin ? 1000 : 0);
}
''';

fn Fresh[T: type](unused tag: T, n: i32) -> i32 {
  return Cpp.Take(Make(n));
}

fn Named[T: type](unused tag: T, t: Ticket*) -> i32 {
  return Cpp.Take(*t);
}

fn Run() {
  Core.Print(Fresh(true, 1));
  Core.Print(Fresh(9 as i32, 2));
  var original: Ticket = Make(3);
  Core.Print(Named(true, &original));
  Core.Print(original.id);
}
