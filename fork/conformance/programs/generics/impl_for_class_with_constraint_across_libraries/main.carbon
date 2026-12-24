// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// KNOWN-FAIL: LINK-FAIL the symbol of a function of an `impl` differs between files if an argument in it is converted to a facet by an `impl` of the same library
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2

import Core library "io";
import library "base";
import library "local";

fn Run() {
  Core.Print(Wrap(Local).(HasId.Id)());
}
