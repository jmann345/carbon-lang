// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// KNOWN-FAIL: OUTPUT-MISMATCH a direct call to an `eval fn` or a builtin function of an impl has the return type of that function and not the one that the interface declares
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   64
//   64
//
// The function of an impl can have another return type than the interface
// declares, if it converts implicitly (docs/design/generics/details.md, "`impl`
// members vs `interface` members"). The call has the declared type, also if the
// function runs during compilation.

import Core library "io";

interface Width { fn Bits() -> i32; }
impl i32 as Width { fn Bits() -> i32 { return 32; } }
impl i64 as Width { fn Bits() -> i32 { return 64; } }
fn Bits[T: Width](unused x: T) -> i32 { return T.(Width.Bits)(); }

interface Seven { eval fn Get() -> i64; }
interface Negate { fn Negated(self) -> i64; }

class Source {}
impl Source as Seven { eval fn Get() -> i32 { return 7; } }
impl i32 as Negate { fn Negated(self) -> i32 = "int.snegate"; }

fn Run() -> i32 {
  Core.Print(Bits(Source.(Seven.Get)()));
  Core.Print(Bits((7 as i32).(Negate.Negated)()));
  return 0;
}
