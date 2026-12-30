// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   12
//   5
//
// The initializer in k reads G(T).n from h with a symbolic argument.

import Core library "io";
import library "h";
import library "k";
fn Run() { Core.Print(K(i32).m); Core.Print(G(i32).n); }
