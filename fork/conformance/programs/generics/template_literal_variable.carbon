// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Integrated templates
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes when a variable has the type of a real or character literal
// EXPECT-EXIT: 42
//
// A template function deduces the type of a literal argument and has a variable
// of that type. Real number and character literals have types too, and a field
// can have the type of a literal (docs/design/expressions/literals.md, "Numeric
// literals", "Character literals" and "Examples").

fn Score[template T: type](var unused answer: T) -> i32 { return 21; }

fn Run() -> i32 { return Score(1.5) + Score('a'); }
