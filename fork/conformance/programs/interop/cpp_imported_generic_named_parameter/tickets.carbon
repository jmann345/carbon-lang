// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "tickets";

import Core library "io";
import Cpp;

class Ticket {
  var id: i32;
  impl as Core.Copy { fn Op(self) -> Self { return {.id = self.id}; } }
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}

fn Make(n: i32) -> Ticket { return {.id = n}; }

inline Cpp '''c++
#ifndef PAY_H_
#define PAY_H_
extern "C" inline int Pay(Carbon::Ticket t, const int& delta) noexcept {
  t.id += delta;
  return t.id;
}
#endif
''';

fn Via[T: type](unused tag: T, t: Ticket) -> i32 {
  return Cpp.Pay(t, 10);
}
