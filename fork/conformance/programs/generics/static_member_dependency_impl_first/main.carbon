// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   7
//
// The runner links the implementation file before k.carbon. Only Touch
// in that file and Run here name K(i32).n. Its initializer reads G(i32).n
// through Read.

import Core library "io";
import library "k";
fn Run() { Core.Print(K(i32).n); Core.Print(Touch()); }
