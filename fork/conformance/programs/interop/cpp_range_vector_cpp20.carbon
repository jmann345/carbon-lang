// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib C++ interop: transparent iteration-abstraction mapping
// KNOWN-FAIL: COMPILE-FAIL `for` over a `std::vector` is rejected when C++ is compiled as C++20
// COMPILE-ARGS: --clang-arg=-std=c++20
// EXPECT-EXIT: 42
//
// A `for` loop over a `std::vector` works in C++20 mode too: the standard
// library containers are ranges (docs/design/interoperability/README.md, "C++
// ranges in `for` loops").

import Cpp library "<vector>";

fn Run() -> i32 {
  var v: Cpp.std.vector(i32);
  v.push_back(30);
  v.push_back(12);
  var sum: i32 = 0;
  for (n: i32 in v) { sum += n; }
  return sum;
}
