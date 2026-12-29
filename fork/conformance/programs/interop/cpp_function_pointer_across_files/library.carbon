// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "library";

import Cpp library "callbacks.h";

fn Apply(f: Cpp.IntFn, n: i32) -> i32 { return f(n); }

fn ApplyToPoint(f: Cpp.PointFn, p: Cpp.callbacks.Point) -> i32 {
  var pair: Cpp.callbacks.Pair(i32) = Cpp.MakePair(100, 20);
  return f(p, &pair);
}

class Handler {
  var f: Cpp.IntFn;
  fn Handle(self, n: i32) -> i32 { return self.f(n); }
}

interface Named { fn Name() -> i32; }
impl Cpp.IntFn as Named { fn Name() -> i32 { return 1; } }

fn MakeSwap() -> Cpp.FnFn { return Cpp.GetSwap(); }
