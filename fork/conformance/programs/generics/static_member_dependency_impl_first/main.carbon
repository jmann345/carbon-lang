// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   7
//
// The implementation requests K(i32).n before k.carbon starts. Its
// initializer reads G(i32).n through Read.

import Core library "io";
import library "k";
fn Run() { Core.Print(K(i32).n); Core.Print(Touch()); }
