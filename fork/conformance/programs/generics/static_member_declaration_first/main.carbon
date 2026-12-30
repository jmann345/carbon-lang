// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   7
//
// The runner links the API before the implementation file.
// Both requests must see seed after its initializer has run.

import Core library "io";
import library "g";

fn Run() {
  Core.Print(G(i32).n);
  Core.Print(Touch());
}
