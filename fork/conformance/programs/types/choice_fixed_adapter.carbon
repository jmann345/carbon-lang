// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// KNOWN-FAIL: OUTPUT-MISMATCH the constructor copies its fixed adapter but the choice skips both copying and cleanup
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   107
//   108
//   50
//   -9
//   -8
//   -7
//
// The alternative containing Token has no dependent part. Copying a Data
// still needs the active Token's own operation, even for Data(i32).

import Core library "io";

class Token {
  adapt i32;
  impl as Core.Copy {
    fn Op(self) -> Self {
      Core.Print(100 + (self as i32));
      return ((self as i32) + 1) as Self;
    }
  }
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-(self as i32)); }
  }
}

fn Make(n: i32) -> Token { return (n + 0) as Token; }

choice Data(T: type) { Fixed(t: Token), Plain(value: T) }

fn Run() {
  var source: Token = Make(7);
  var a: Data(i32) = Data(i32).Fixed(source);
  var unused b: Data(i32) = a;
  Core.Print(50);
}
