// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception


library "a";
import Core library "io";
import Cpp inline '''c++
#ifndef TICKET_TAKE
#define TICKET_TAKE
template <class T> int Take(T t) {
  t.id += 5;
  return t.id;
}
#endif
''';

class Ticket {
  var id: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(1000 + self.id); }
  }
}

fn Make(n: i32) -> Ticket {
  returned var t: Ticket = {.id = n};
  return var;
}

fn A() -> i32 { return Cpp.Take(Make(1)); }
