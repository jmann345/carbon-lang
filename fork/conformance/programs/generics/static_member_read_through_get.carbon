// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   12
//   5
//
// The initializer of b reads a through a function in the same class.

import Core library "io";
fn Seven() -> i32 { return 7; }
class G(T: type) {
  static var a: i32 = 5;
  fn Get() -> i32 { return a + Seven(); }
  static var b: i32 = Get();
}
fn Run() { Core.Print(G(i32).b); Core.Print(G(i32).a); }
