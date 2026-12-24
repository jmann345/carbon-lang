// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "deep";

interface Sized { fn Size(self) -> i32; }

class Inner {
  var k: i32;
  fn Triple(self) -> i32 { return 3 * self.k; }
}
class Deep(T: type) {
  var t: T;
  var inner: Inner;
  fn Get(self) -> i32 { return self.inner.k; }
  fn Set(ref self, n: i32) { self.inner.k = n; }
  extend impl as Sized { fn Size(self) -> i32 { return self.inner.k + 1000; } }
}
