// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes if a function of a generic `impl` is an alias of a function of the class whose type differs from the declared one
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//
// A function of an impl can be an alias of a function of the class, also if the
// impl is generic. Here the result converts to the type that the interface declares
// (docs/design/generics/details.md, "`impl` members vs `interface` members").

import Core library "io";

interface GetLong { fn Get(self) -> i64; }

class Box(T: type) {
  var n: i32;
  fn Get32(self) -> i32 { return self.n; }
}
impl forall [T: type] Box(T) as GetLong { alias Get = Box(T).Get32; }

fn Run() -> i32 {
  let box: Box(bool) = {.n = 7};
  let n: i64 = box.(GetLong.Get)();
  Core.Print(n as i32);
  return 0;
}
