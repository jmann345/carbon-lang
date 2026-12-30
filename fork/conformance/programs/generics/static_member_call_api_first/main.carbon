// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   7
//
// The API file calls Get before the implementation file starts. Only
// the definition of Get names G(i32).n.

import Core library "io";
import library "m";
fn Run() { Core.Print(a); Core.Print(Get()); }
