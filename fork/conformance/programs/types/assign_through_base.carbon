// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Single inheritance
// KNOWN-FAIL: OUTPUT-MISMATCH direct replacement of a base installs the temporary's virtual table
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//   7
//   2
//
// The base gains the new data. Both calls still have a D as their receiver.

import Core library "io";

base class B {
  var n: i32;
  virtual fn Id(self) -> i32 { return 1; }
  impl as Core.Copy { fn Op(self) -> Self { return {.n = self.n}; } }
}

class D {
  extend base: B;
  override fn Id(self) -> i32 { return 2; }
}

fn Call(p: B*) -> i32 { return p->Id(); }

fn Replace[T: Core.Copy & Core.Destroy](p: T*, src: T) { *p = src; }

fn Run() -> i32 {
  var d: D = {.base = {.n = 1}};
  var b: B = {.n = 7};
  Core.Print(Call(&d));
  let p: B* = &d;
  Replace(p, b);
  Core.Print(d.n);
  Core.Print(Call(&d));
  return 0;
}
