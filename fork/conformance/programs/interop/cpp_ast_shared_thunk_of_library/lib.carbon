// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "lib";

import Cpp;

class Counter {
  var n: i32;
  fn Get(ref self) -> i32 { return self.n; }
}

fn MakeCounter(n: i32) -> Counter { return {.n = n}; }

fn AddOne(n: i32) -> i32 { return n + 1; }

inline Cpp '''c++
inline int CallAddOne(int n) { return Carbon::AddOne(n); }
inline int CallGet(int n) {
  Carbon::Counter counter = Carbon::MakeCounter(n);
  return counter.Get();
}
''';
