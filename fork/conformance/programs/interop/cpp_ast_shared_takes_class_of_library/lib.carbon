// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "lib";

import Cpp;

class Counter {
  var n: i32;
  fn Get(self) -> i32 { return self.n; }
}

inline Cpp '''c++
inline int ReadInCpp(Carbon::Counter counter) { return counter.Get(); }
''';

fn ReadThroughLib(n: i32) -> i32 {
  let counter: Counter = {.n = n};
  return Cpp.ReadInCpp(counter);
}
