// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — synthesizing Carbon overloads for imported C++ types
// EXPECT-EXIT: 42
//
// An explicit conversion must retain the const lvalue receiver.

import Cpp inline '''c++
struct Number {
  int n;
  explicit operator int() & { return n + 1; }
  explicit operator int() const& { return n; }
  explicit operator int() const&& { return n + 2; }
};
inline Number Make() { return {42}; }
''';

fn Read(p: const Cpp.Number*) -> i32 { return (*p) as i32; }

fn Run() -> i32 {
  var number: Cpp.Number = Cpp.Make();
  return Read(&number);
}
