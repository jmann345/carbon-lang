// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib C++ interop: transparent iteration-abstraction mapping
// KNOWN-FAIL: COMPILE-FAIL `for` over an unordered C++ container is rejected
// EXPECT-EXIT: 42
//
// A `for` loop visits every element of a `std::unordered_set`: 5 + 10 + 27. The
// standard library containers are ranges
// (docs/design/interoperability/README.md, "C++ ranges in `for` loops").

import Cpp library "<unordered_set>";

fn Run() -> i32 {
  var s: Cpp.std.unordered_set(i32);
  s.insert(5);
  s.insert(10);
  s.insert(27);
  var sum: i32 = 0;
  for (n: i32 in s) { sum += n; }
  return sum;
}
