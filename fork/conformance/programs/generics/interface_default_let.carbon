// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// KNOWN-FAIL: COMPILE-FAIL `default let` for an associated constant is not implemented
// EXPECT-EXIT: 42
//
// An interface gives its associated type a default, and an impl that names none
// uses it (docs/design/generics/details.md, "Interface defaults").

interface Doubler {
  default let Result: type = Self;
  fn Double(self) -> Result;
}

impl i32 as Doubler {
  fn Double(self) -> i32 { return self * 2; }
}

fn Run() -> i32 { return (21 as i32).(Doubler.Double)(); }
