// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: generic functions and types
// KNOWN-FAIL: OUTPUT-MISMATCH calls the member of the first class twice
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2

import Core library "io";

class Left { fn F() -> i32 { return 1; } }
class Right { fn F() -> i32 { return 2; } }

fn Call[template T: type](f: T) -> i32 { return f(); }

fn Run() {
  Core.Print(Call(Left.F));
  Core.Print(Call(Right.F));
}
