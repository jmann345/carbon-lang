// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   7
//   7
//   8
//   9
//   9
//
// An empty adapter with an explicit assignment operator stays alive
// across the operator call. The two variables die only on scope exit.

import Core library "io";

class Token {
  adapt {};
  impl as Core.AssignWith(Self) {
    fn Op(ref unused self, unused other: Self) { Core.Print(7); }
  }
  impl as Core.DestroyImpl {
    fn Op(ref unused self) { Core.Print(9); }
  }
}

fn Checked[T: Core.Assign](ref a: T, b: T) { a = b; }
fn Template[template T: type](ref a: T, b: T) { a = b; }

fn Run() -> i32 {
  var a: Token = {} as Token;
  var b: Token = {} as Token;
  a = b;
  Checked(ref a, b);
  Template(ref a, b);
  Core.Print(8);
  return 0;
}
