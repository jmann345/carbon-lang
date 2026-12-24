// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "classes";

interface HasId {
  fn Id() -> i32;
}
interface HasElement { let Element: type; }
class Wrap(T: type) {}
class Constant[T: type](X: T) {}
