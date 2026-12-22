// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — importing/calling C++ functions and methods
// KNOWN-FAIL: COMPILE-FAIL a `const` value has no operators
// EXPECT-EXIT: 49
//
// The elements of a `std::vector` parameter and the target of a `const i32*`
// are `const i32` and have the operators of `i32`: impl lookup ignores the
// `const` qualification (docs/design/values.md, "`const`-qualified types").

import Cpp library "<vector>";

fn Product(v: Cpp.std.vector(i32)) -> i32 { return v[0] * v[1]; }

fn Next(p: const i32*) -> i32 { return *p + 1; }

fn Run() -> i32 {
  var v: Cpp.std.vector(i32);
  v.push_back(6);
  v.push_back(7);
  return Product(v) + Next(&v[0]);
}
