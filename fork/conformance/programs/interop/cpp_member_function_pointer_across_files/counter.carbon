// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "counter";

import Cpp;

class Counter {
  var n: i32;
  fn Add(self, i: i32) -> i32 { return self.n + i; }
  fn Sub(self, i: i32) -> i32 { return self.n - i; }
}

inline Cpp '''c++
using CounterMember = int (Carbon::Counter::*)(int) const;
inline int CallCounter(CounterMember member, const Carbon::Counter& counter) {
  return (counter.*member)(5);
}
''';

let sub: Cpp.CounterMember = Counter.Sub;

fn Call(member: Cpp.CounterMember, counter: Counter) -> i32 {
  return Cpp.CallCounter(member, counter);
}

// Each file that calls this emits the code for it.
fn AddAndSub[T: Core.Copy & Core.Destroy](x: T, counter: Counter) -> (T, i32) {
  return (x, Call(Counter.Add, counter) * 100 + Call(sub, counter));
}
