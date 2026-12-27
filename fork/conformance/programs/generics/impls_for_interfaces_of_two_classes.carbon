// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: generic functions and types
// KNOWN-FAIL: COMPILE-FAIL interfaces with the same name in two classes have one fingerprint, so two `impl`s that differ only in such an interface get one name, and the compiler crashes
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//
// `Left.I` and `Right.I` are different interfaces, so `Cell(Left.I)` and
// `Cell(Right.I)` are different types with an `impl` each.

import Core library "io";

class Left { interface I {} }
class Right { interface I {} }

class Cell(T: type) { var n: i32; }
interface Name { fn Get(self) -> i32; }
impl Cell(Left.I) as Name { fn Get(self) -> i32 { return 1; } }
impl Cell(Right.I) as Name { fn Get(self) -> i32 { return 2; } }

fn Get[T: Name](x: T) -> i32 { return x.(Name.Get)(); }

fn Run() {
  let left: Cell(Left.I) = {.n = 0};
  let right: Cell(Right.I) = {.n = 0};
  Core.Print(Get(left));
  Core.Print(Get(right));
}
