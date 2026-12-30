// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   7
//
// The initializer of a reads G(C).n through Get. C belongs to this file.

import Core library "io";
import library "h";
class C {}
fn Get() -> i32 { return G(C).n; }
var a: i32 = Get();
fn Run() { Core.Print(a); Core.Print(G(C).n); }
