// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   3
//   2
//
// The adapter needs no value bytes. Its two successive object lifetimes
// still each end with a destructor call.

import Core library "io";

class Token {
  adapt {};
  impl as Core.DestroyImpl {
    fn Op(ref unused self) { Core.Print(2); }
  }
}

fn Make() -> Token {
  Core.Print(1);
  return {} as Token;
}

fn Run() -> i32 {
  var t: Token = {} as Token;
  t = Make();
  Core.Print(3);
  return 0;
}
