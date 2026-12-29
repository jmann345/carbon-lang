// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   103
//   80
//   104
//   80
//   105
//   50
//   -6
//   -5
//   -4
//   -3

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

choice In(T: Core.Copy & Core.Destroy) { Has(v: T), No }

class Box {
  var inner: In(Token);
  impl as Core.Copy {
    fn Op(self) -> Self {
      Core.Print(80);
      return {.inner = self.inner};
    }
  }
}

choice Out(T: type) { Some(value: Box), None }

fn Run() {
  var s: Token = Make(3);
  var box: Box = {.inner = In(Token).Has(s)};
  var a: Out(i32) = Out(i32).Some(box);
  var unused b: Out(i32) = a;
  Core.Print(50);
}
