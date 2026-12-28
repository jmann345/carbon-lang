// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Integrated templates
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   3
//
// Functions of the same name in different classes have different types, so a
// template called with each of them has a different specialization for each
// (docs/design/templates.md).

import Core library "io";

class Left { fn F() -> i32 { return 1; } }
class Right { fn F() -> i32 { return 2; } }
class Outer { class Left { fn F() -> i32 { return 3; } } }

fn Call[template T: type](f: T) -> i32 { return f(); }

fn Run() {
  Core.Print(Call(Left.F));
  Core.Print(Call(Right.F));
  Core.Print(Call(Outer.Left.F));
}
