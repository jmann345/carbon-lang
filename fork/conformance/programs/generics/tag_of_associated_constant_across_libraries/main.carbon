// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   42
//   17
//
// Neither path imports "types" directly into this file. The associated
// constant in each result type must match the one in the parameter type.

import Core library "io";
import library "make";
import library "read";

fn Run() {
  Core.Print(ReadInt(MakeInt(42)));
  Core.Print(ReadBool(MakeBool(17)));
}
