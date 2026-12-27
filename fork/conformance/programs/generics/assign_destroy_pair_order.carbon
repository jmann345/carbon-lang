// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   12
//   11
//   -2
//   -1
//   100
//   -11
//   -12
//
// Both calls read the old elements before either destructor runs. The
// two old elements and then the two new ones die in reverse field order.

import Core library "io";

class Key(T: type) {
  var n: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-self.n); }
  }
}

fn Renew[T: type](k: Key(T)) -> Key(T) {
  Core.Print(k.n + 10);
  return {.n = k.n + 10};
}

fn Exchange[T: type](ref pair: (Key(T), Key(T))) {
  pair = (Renew(pair.1), Renew(pair.0));
}

fn Run() -> i32 {
  var p: (Key(i32), Key(i32)) = ({.n = 1}, {.n = 2});
  Exchange(ref p);
  Core.Print(100);
  return 0;
}
