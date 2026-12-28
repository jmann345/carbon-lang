// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — importing/calling C++ functions and methods
// KNOWN-FAIL: RUN-FAIL the instantiated operator increments the caller's counter
// EXPECT-EXIT: 40

import Cpp inline '''c++
struct Counter {
  int hits;
  int operator+(int k) { ++hits; return k; }
  int operator+(int k) const { return k; }
};
''';

fn Peek[template T: type](c: T) -> i32 { return c + (3 as i32); }

fn Run() -> i32 {
  var c: Cpp.Counter = Cpp.Counter.Counter();
  c.hits = 40;
  let unused r: i32 = Peek(c);
  return c.hits;
}
