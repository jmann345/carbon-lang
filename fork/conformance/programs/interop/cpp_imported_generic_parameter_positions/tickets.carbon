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
#ifndef PAIR_H_
#define PAIR_H_
extern "C" inline int Pair(Carbon::Ticket a, Carbon::Ticket b) noexcept {
  a.id += 10;
  b.id += 20;
  return a.id + b.id;
}
#endif
''';

fn Via[T: type](unused tag: T, t: Ticket, n: i32) -> i32 {
  if (n == 0) { return 42; }
  return Cpp.Pair(Make(n), t);
}
