// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// KNOWN-FAIL: COMPILE-FAIL a choice alternative cannot carry a tuple or a `str`
// EXPECT-EXIT: 42
//
// One alternative of a choice holds a tuple and another a string: any type can
// be a payload, even one that is not trivially copyable (docs/design/unions.md,
// "Relationship to choice types").

choice Token { Position(at: (i32, i32)), Word(text: str) }

fn Weight(t: Token) -> i32 {
  if (let .Position(at: (i32, i32)) = t) { return at.0 + at.1; }
  if (let .Word(text: str) = t) { return text.Size() as i32; }
  return 0;
}

fn Run() -> i32 {
  return Weight(Token.Position((30, 7))) + Weight(Token.Word("hello"));
}
