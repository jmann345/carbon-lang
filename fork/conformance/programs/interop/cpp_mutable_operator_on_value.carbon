// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — importing/calling C++ functions and methods
// KNOWN-FAIL: RUN-FAIL C++ operator+ modifies the caller's object through a Carbon value parameter
// EXPECT-EXIT: 40
//
// A value parameter must not let the callee write the caller's object.

import Cpp inline '''c++
struct Counter {
  int hits;
  int operator+(int k) { ++hits; return k; }
};
''';

fn Peek(c: Cpp.Counter) -> i32 { return c + (3 as i32); }
fn Run() -> i32 {
  var c: Cpp.Counter = Cpp.Counter.Counter();
  c.hits = 40;
  let unused r: i32 = Peek(c);
  return c.hits;
}
