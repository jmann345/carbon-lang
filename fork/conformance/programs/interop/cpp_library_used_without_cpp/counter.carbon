// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "counter";

import Cpp inline '''c++
struct Counter {
  ~Counter() {}
  int Next() { return ++value; }
  int value = 0;
};
''';

fn CountTo(n: i32) -> i32 {
  var counter: Cpp.Counter = Cpp.Counter.Counter();
  while (counter.Next() < n) {}
  return counter.value;
}

fn Twice[T: Core.Copy](t: T) -> (T, T) { return (t, t); }
