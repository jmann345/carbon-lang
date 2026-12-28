// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Importing
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   25
//   10
//   23
//   45
//
// Both Key implementations live only here. The imported generic impl
// must retain the caller's specific in direct and checked generic calls.

import Core library "io";
import library "boxes";

class A {}
impl A as Key { fn Id() -> i32 { return 10; } }
class B {}
impl B as Key { fn Id() -> i32 { return 20; } }

fn Run() {
  let a: Box(A) = {.n = 3};
  let b: Box(B) = {.n = 5};
  Core.Print(b.(HasValue.Read)());
  Core.Print(Box(A).(HasValue.Tag)());
  Core.Print(Both(a));
  Core.Print(Both(b));
}
