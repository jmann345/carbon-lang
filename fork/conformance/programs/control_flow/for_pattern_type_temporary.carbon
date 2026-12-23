// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Control flow: loops incl. range-based and C/C++ loop equivalents
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   -100
//   0
//   1
//   2
//   -100
//
// The type in the pattern of a `for` is evaluated once, not in each pass. So a
// temporary that it makes is destroyed once, after the loop, as that of a `let`
// is destroyed at the end of its scope.

import Core library "io";

class Key {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}
eval fn MakeKey() -> Key { return {.id = 100}; }
eval fn TypeFor(unused key: Key) -> type { return i32; }

fn Let() {
  let n: TypeFor(MakeKey()) = 1;
  Core.Print(n);
}

fn For() {
  for (n: TypeFor(MakeKey()) in Core.Range(3)) { Core.Print(n); }
}

fn Run() -> i32 {
  Let();
  For();
  return 0;
}
