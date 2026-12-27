// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Integrated templates
// KNOWN-FAIL: OUTPUT-MISMATCH functions with the same name in two classes have one fingerprint, so a template with one of them as its argument is only lowered for the first
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//
// Each call reaches the function that was passed: `Left.F` and `Right.F` are
// different functions, and each has a type of its own.

import Core library "io";

class Left { fn F() -> i32 { return 1; } }
class Right { fn F() -> i32 { return 2; } }

fn Call[template T: type](f: T) -> i32 { return f(); }

fn Run() {
  Core.Print(Call(Left.F));
  Core.Print(Call(Right.F));
}
