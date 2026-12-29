// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// KNOWN-FAIL: COMPILE-FAIL a destructor on the private payload tuple prevents trivial destruction of a choice of a pointer
// EXPECT-EXIT: 42
// EXPECT-STDOUT:
//   42
//
// Only the declared singleton tuple owns this destructor.

import Core library "io";

class N { var n: i32; }
impl (N*,) as Core.DestroyImpl {
  fn Op(ref self) { Core.Print(self.0->n); }
}

choice S(T: Core.Copy & Core.Destroy) { Full(v: T), No }

fn Run() -> i32 {
  S(N*) as Core.TrivialDestroy;
  var n: N = {.n = 42};
  var unused tuple: (N*,) = (&n,);
  var s: S(N*) = S(N*).Full(&n);
  if (let .Full(p: N*) = s) { return p->n; }
  return 0;
}
