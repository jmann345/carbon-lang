// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 9
//
// The file initializer reads the constant-initialized member. Its address
// is needed only by that read.

class G(T: type) {
  static var x: i32 = 9;
  static var y: i32 = x;
}

fn Run() -> i32 { return G(i32).y; }
