// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "tickets";

import Cpp;

var credited: i32 = 0;
var drops: i32 = 0;

class Ticket {
  var amount: i32;
  var credit: i32;
  impl as Core.Copy {
    fn Op(self) -> Self { return {.amount = self.amount, .credit = self.credit}; }
  }
  impl as Core.DestroyImpl {
    fn Op(ref self) {
      credited += self.credit;
      drops += 1;
    }
  }
}

fn Make(n: i32) -> Ticket { return {.amount = n, .credit = 0}; }
fn Credit() -> i32 { return credited; }
fn Drops() -> i32 { return drops; }

inline Cpp '''c++
#ifndef COMMIT_H_
#define COMMIT_H_
extern "C" inline int Commit(Carbon::Ticket t, const int& fee) noexcept {
  t.credit = t.amount + fee;
  return t.credit;
}
#endif
''';

fn Via[T: type](unused tag: T, n: i32) -> i32 {
  return Cpp.Commit(Make(n), 10);
}

fn InLibrary(n: i32) -> i32 { return Via(true, n); }
