// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "scaled";

interface HasValue { let Value: i32; }
class One {}
impl One as HasValue where .Value = 1 {}
class Two {}
impl Two as HasValue where .Value = 2 {}

interface Scaled(N: HasValue) {
  fn F(self, by: i32 = N.Value) -> i32;
}
class Box(N: HasValue) { var n: i32; }
impl forall [N: HasValue] Box(N) as Scaled(N) {
  fn F(self, by: i32 = N.Value) -> i32 { return self.n + by; }
}
