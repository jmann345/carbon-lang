// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "lib";

interface Op { fn Do(n: i32) -> i32; }

base class Shape(T: Op & Core.Destroy) {
  var n: i32;
  virtual fn Get(self) -> i32 { return T.(Op.Do)(self.n); }
}

base class Adapter(T: Op & Core.Destroy) { adapt Shape(T); }

interface Source(T: Op & Core.Destroy) {
  fn Make(n: i32) -> partial Adapter(T);
}

fn Complete[T: Op & Core.Destroy, S: Source(T)](
    unused source: S, unused p: T*, n: i32) -> Adapter(T) {
  return S.(Source(T).Make)(n);
}
