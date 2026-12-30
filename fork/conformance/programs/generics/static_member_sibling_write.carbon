// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 42
//
// The call that initializes y writes x through its address. The first use
// of x in Run must still see that write.

fn Write(p: i32*) -> i32 {
  *p = 41;
  return 1;
}

class G(T: type) {
  static var x: i32;
  static var y: i32 = Write(&x);
}

fn Run() -> i32 { return G(i32).x + G(i32).y; }
