// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — importing/calling C++ functions and methods
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   43
//   43
//
// The builtin pointer addition candidate leaves lookup to Carbon.
// The Carbon impl does not need either ambiguous pointer conversion.

import Core library "io";
import Cpp inline '''c++
struct A { operator const volatile int*() const { return nullptr; } };
struct B { operator const volatile int*() const { return nullptr; } };
struct K : A, B {
  long n;
  K(int i) : n(i) {}
  K(const K&) = default;
};
''';

impl Cpp.K as Core.AddWith(i64) where .Result = i64 {
  fn Op(self, o: i64) -> i64 { return self.n + o; }
}

fn Direct(x: Cpp.K) -> i64 { return x + (3 as i64); }

fn Checked[T: Core.AddWith(i64) where .Result = i64](x: T) -> i64 {
  return x + (3 as i64);
}

fn Run() -> i32 {
  var x: Cpp.K = Cpp.K.K(40);
  Core.Print(Direct(x) as i32);
  Core.Print(Checked(x) as i32);
  return 0;
}
