// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: dedicated control flow constructs
// KNOWN-FAIL: OUTPUT-MISMATCH a Result and its control flow skip the copy and destruction of an error that the caller still owns
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   104
//   -4
//   105
//   106
//   -6
//   -5
//   7
//   -7
//   50
//
// Failure, Break and FromBreak each own a new copy of the error.

import Core library "io";

class Copyable {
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

fn MakeN(x: i32) -> Copyable { return (x + 0) as Copyable; }

fn F(x: i32) -> Core.Result(i32, Copyable) {
  var e: Copyable = MakeN(x);
  return Core.Result(i32, Copyable).Failure(e);
}

fn G(x: i32) -> Core.Result(i32, Copyable) {
  return Core.Result(i32, Copyable).Success(F(x)?);
}

fn Run() {
  match (G(4)) {
    case .Success(v: i32) => { Core.Print(v); }
    case .Failure(e: Copyable) => { Core.Print(e as i32); }
  }
  Core.Print(50);
}
