// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// KNOWN-FAIL: COMPILE-FAIL proving destruction of a pointer payload repeats the lookup for its enclosing class
// EXPECT-EXIT: 42
//
// The inner choice holds a pointer. Copying it needs no copy of its pointee.

choice S(T: Core.Copy & Core.Destroy) { Full(v: T), No }

class N {
  var next: S(N*);
  var n: i32;
  impl as Core.Copy {
    fn Op(self) -> Self { return {.next = self.next, .n = self.n + 2}; }
  }
}

fn Run() -> i32 {
  var x: N = {.next = S(N*).No, .n = 40};
  if (let .Full(y: N) = S(N).Full(x)) { return y.n; }
  return 0;
}
