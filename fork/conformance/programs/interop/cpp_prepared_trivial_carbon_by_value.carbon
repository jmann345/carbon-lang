// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// KNOWN-FAIL: OUTPUT-MISMATCH a class argument causes the ticket to be destroyed twice
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   142
//   42
//   1
//
// Step is a separate Carbon class with no destructor. Passing it by
// value must preserve the single Ticket that Take updates. An extra
// destruction of the unmodified factory result would print 138.

import Core library "io";
import Cpp;

var drops: i32 = 0;

class Ticket {
  var id: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) {
      Core.Print(100 + self.id);
      drops += 1;
    }
  }
}

fn Make(n: i32) -> Ticket { return {.id = n}; }

class Step { var amount: i32; }
fn Delta(n: i32) -> Step { return {.amount = n}; }

inline Cpp '''c++
int Take(Carbon::Step step, Carbon::Ticket t) noexcept {
  t.id += step.amount;
  return t.id;
}
''';

fn Call() -> i32 { return Cpp.Take(Delta(4), Make(38)); }

fn Run() -> i32 {
  Core.Print(Call());
  Core.Print(drops);
  return 0;
}
