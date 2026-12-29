// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "tickets";

import Core library "io";
import Cpp;

class Ticket {
  var id: i32;
  impl as Core.Copy { fn Op(self) -> Self { return {.id = self.id}; } }
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(self.id); } }
}

fn Make(n: i32) -> Ticket { return {.id = n}; }

inline Cpp '''c++
#ifndef TAKE_H_
#define TAKE_H_
extern "C" inline int Take(Carbon::Ticket t) noexcept {
  t.id += 10;
  return t.id + 100;
}
#endif
''';

fn Via[T: type](unused tag: T, n: i32) -> i32 {
  return Cpp.Take(Make(n));
}
