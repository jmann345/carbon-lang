// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — exporting Carbon operator overloads into C++
// KNOWN-FAIL: OUTPUT-MISMATCH C++ doesn't see a member that comes from a `default fn`, and calls the one for `i32`
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   1
//
// C++20 can also use `==` for this. Before that, `!=` is an operator of its own.

import Core library "io";
import Cpp;

class X { var v: i32; }

impl X as Core.EqWith(i32) {
  fn Equal(unused self, unused n: i32) -> bool { return true; }
  fn NotEqual(unused self, unused n: i32) -> bool { return false; }
}
impl X as Core.EqWith(bool) {
  fn Equal(unused self, unused n: bool) -> bool { return false; }
}

inline Cpp '''c++
inline int NotEqual(const Carbon::X& x) { return x != true ? 1 : 0; }
''';

fn Run() -> i32 {
  let x: X = {.v = 10};
  Core.Print(Cpp.NotEqual(x));
  if (x != true) { Core.Print(1); } else { Core.Print(0); }
  return 0;
}
