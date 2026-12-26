// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Control flow: matching — sum-type consumption incl. std::variant/std::optional interop
// KNOWN-FAIL: COMPILE-FAIL an alternative pattern nested in a payload position, as in `case .Dot(.Red)`, is rejected with "name `.Self` not found"
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   0
//
// The arguments of an alternative pattern are patterns, so a payload that is a
// choice is matched with an alternative pattern of its own
// (docs/design/pattern_matching.md, "Alternative patterns").

import Core library "io";

choice Color { Red, Green }
choice Shape { Dot(c: Color), Empty }

fn Code(s: Shape) -> i32 {
  match (s) {
    case .Dot(.Red) => { return 1; }
    case .Dot(.Green) => { return 2; }
    case .Empty => { return 0; }
  }
}

fn Run() -> i32 {
  Core.Print(Code(Shape.Dot(Color.Red)));
  Core.Print(Code(Shape.Dot(Color.Green)));
  Core.Print(Code(Shape.Empty));
  return 0;
}
