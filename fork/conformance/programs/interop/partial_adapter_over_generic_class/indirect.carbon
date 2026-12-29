// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "indirect";

import library "count";

// This file has no C++ code, but a virtual function calls some.
base class IndirectShape(T: Core.Destroy) {
  var n: i32;
  virtual fn Get(self) -> i32 {
    var n: i32 = self.n;
    return CountTwice(&n, n);
  }
}

base class IndirectAdapter {
  adapt IndirectShape(i32);
  fn Make(n: i32) -> partial Self {
    return ({.n = n} as (partial IndirectShape(i32))) as (partial Self);
  }
  fn GetN(self) -> i32 { return (self as IndirectShape(i32)).n; }
}
