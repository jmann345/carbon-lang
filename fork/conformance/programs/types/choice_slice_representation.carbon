// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// KNOWN-FAIL: COMPILE-FAIL checking the choice's copy looks up DestroyImpl for the private storage struct of Slice
// EXPECT-EXIT: 42
//
// The fields of a Slice have the same layout as this struct. Using the
// slice here should leave the struct's destructor available to define.

class N { var n: i32; }
impl N as Core.Copy {
  fn Op(self) -> Self { return {.n = self.n}; }
}

choice C(T: Core.Copy & Core.Destroy) { One(v: T), Zero }

fn F() {
  var unused c: C(Core.Slice(N)) = C(Core.Slice(N)).Zero;
}

impl {.ptr: N*, .size: i64} as Core.DestroyImpl {
  fn Op(ref unused self) {}
}

fn Run() -> i32 {
  F();
  return 42;
}
