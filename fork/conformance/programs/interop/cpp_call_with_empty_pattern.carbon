// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// KNOWN-FAIL: OUTPUT-MISMATCH a pattern without elements takes the argument of the next parameter, if that converts to `()`
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   23
//
// C++ has no parameter for `()`, so the two arguments are those of `b` and `c`.

import Core library "io";
import Cpp;

class Number { var n: i32; }
impl Number as Core.Copy { fn Op(self) -> Self { return {.n = self.n}; } }
impl i32 as Core.ImplicitAs(Number) {
  fn Convert(self) -> Number { return {.n = self}; }
}
impl Number as Core.ImplicitAs(()) {
  fn Convert(unused self) -> () { return (); }
}

fn Take((), b: Number, c: Number = {.n = 9}) -> i32 { return b.n * 10 + c.n; }
fn Make(n: i32) -> Number { return {.n = n}; }

inline Cpp '''c++
inline int Call() { return Carbon::Take(Carbon::Make(2), Carbon::Make(3)); }
''';

fn Run() {
  Core.Print(Cpp.Call());
}
