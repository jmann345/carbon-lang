// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// KNOWN-FAIL: OUTPUT-MISMATCH a direct call to a function of an impl has the return type of that function if the interface declares a `val` result
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   64
//
// The function of an impl can have another return type than the interface
// declares, if it converts implicitly (docs/design/generics/details.md, "`impl`
// members vs `interface` members"). The call has the declared type, also if the
// result is a value.

import Core library "io";

interface Width { fn Bits() -> i32; }
impl i32 as Width { fn Bits() -> i32 { return 32; } }
impl i64 as Width { fn Bits() -> i32 { return 64; } }
fn Bits[T: Width](unused x: T) -> i32 { return T.(Width.Bits)(); }

interface Get { fn GetLong(self) -> val i64; }

class Source { var n: i32; }
impl Source as Get { fn GetLong(self) -> val i32 { return self.n; } }

fn Run() -> i32 {
  let source: Source = {.n = 7};
  Core.Print(Bits(source.(Get.GetLong)()));
  return 0;
}
