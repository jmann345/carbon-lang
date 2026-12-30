// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — exporting Carbon operator overloads into C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   15
//   7
//   3
//
// C++ can't complete `Pair`, because it has no tuples. So it can't call the
// operators that return one, but that must not make the others an error.

import Core library "io";
import Cpp;

class Pair { var values: (i32, i32); }

class X { var v: i32; }

impl X as Core.AddWith(i32) where .Result = i32 {
  fn Op(self, n: i32) -> i32 { return self.v + n; }
}
impl X as Core.AddWith(X) where .Result = Pair {
  fn Op(self, other: X) -> Pair { return {.values = (self.v, other.v)}; }
}
impl X as Core.IndexWith(i32) where .ElementType = i32 {
  fn At(self, n: i32) -> i32 { return self.v - n; }
}
impl X as Core.IndexWith(X) where .ElementType = Pair {
  fn At(self, other: X) -> Pair { return {.values = (self.v, other.v)}; }
}

inline Cpp '''c++
inline int Add(const Carbon::X& x) { return x + 5; }
inline int Subscript(const Carbon::X& x) { return x[3]; }
''';

fn Run() -> i32 {
  let x: X = {.v = 10};
  Core.Print(Cpp.Add(x));
  Core.Print(Cpp.Subscript(x));
  let y: X = {.v = 3};
  Core.Print((x + y).values.1);
  return 0;
}
