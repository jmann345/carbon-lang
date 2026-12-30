// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   31
//   90
//   17
//   17
//
// The omitted initializer selects a user-defined default. F-084 keeps
// this call on the existing startup path, once for the declaration.

import Core library "io";

class Token {
  var n: i32;
  impl as Core.Default {
    fn Op() -> Self {
      Core.Print(31);
      return {.n = 17};
    }
  }
}

class Holder(T: type) { static var token: Token; }

fn Run() {
  Core.Print(90);
  Core.Print(Holder(i32).token.n);
  Core.Print(Holder(i64).token.n);
}
