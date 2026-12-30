// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Control flow: conditions
// KNOWN-FAIL: OUTPUT-MISMATCH a lambda body destroys its right operand before the call that uses it
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   9
//   1009
//   700
//   -9
//   600
//   701
//   600
//
// The first call keeps the object alive through Show. The second call
// short-circuits before Make and has no object to destroy.

import Core library "io";

class Object {
  var n: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-self.n); }
  }
}

fn Make(n: i32) -> Object {
  Core.Print(n);
  return {.n = n};
}

fn Test(x: Object) -> bool {
  Core.Print(1000 + x.n);
  return x.n > 5;
}

fn Show(b: bool) {
  if (b) { Core.Print(700); } else { Core.Print(701); }
}

fn Run() {
  let f: auto = fn (b: bool) {
    Show(b and Test(Make(9)));
    Core.Print(600);
  };
  f(true);
  f(false);
}
