// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — importing/calling C++ functions and methods
// KNOWN-FAIL: RUN-FAIL the checked generic calls the mutable overload and returns 41
// EXPECT-EXIT: 40
//
// A direct call on the value uses the const overload. Passing the same
// object through a checked generic must also leave the counter alone.

import Cpp inline '''c++
struct Counter {
  int hits;
  int operator+(int k) { ++hits; return k; }
  int operator+(int k) const { return k; }
};
''';

fn Peek[T: Core.AddWith(i32) where .Result = i32](c: T) -> i32 {
  return c + (3 as i32);
}

fn Run() -> i32 {
  var c: Cpp.Counter = Cpp.Counter.Counter();
  c.hits = 40;
  let unused r: i32 = Peek(c);
  return c.hits;
}
