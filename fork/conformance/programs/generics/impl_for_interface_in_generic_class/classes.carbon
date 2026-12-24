// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "classes";

interface HasId {
  fn Id() -> i32;
}
class Wrap(T: type) {}
class Outer(T: type) {
  interface Inner {}
}
