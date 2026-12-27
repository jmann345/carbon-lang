// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// KNOWN-FAIL: COMPILE-FAIL lowering crashes on a checked generic constrained by `Core.AssignWith(Core.IntLiteral)` or `Core.AssignWith(Core.CharLiteral)`: it can't call the impl's `Op`, whose conversion of the literal is compile-time only
// EXPECT-EXIT: 0
//
// A checked generic that requires assignment from a literal type assigns a
// literal through the impl that the type of the specific has
// (docs/design/assignment.md, "Built-in types").

fn SetInt[T: Core.AssignWith(Core.IntLiteral)](ref a: T) { a = 7; }

fn SetChar[T: Core.AssignWith(Core.CharLiteral)](ref a: T) { a = 'z'; }

fn Run() -> i32 {
  var n: i32 = 0;
  SetInt(ref n);
  if (n != 7) { return 1; }
  var c: char = 'a';
  SetChar(ref c);
  if (c != 'z') { return 2; }
  return 0;
}
