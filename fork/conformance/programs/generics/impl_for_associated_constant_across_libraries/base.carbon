// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "base";

interface HasId {
  fn Id() -> i32;
}
interface HasKey(T: type) { let Key: type; }
class Constant[T: type](X: T) {}

impl forall [T: type] T as HasId {
  fn Id() -> i32 { return 1; }
}
