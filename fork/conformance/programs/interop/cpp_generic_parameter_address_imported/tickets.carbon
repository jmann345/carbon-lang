// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "tickets";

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
