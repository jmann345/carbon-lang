// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "name";

interface Name {
  fn Get() -> i32;
  fn Count(generic T: type, n: i32) -> i32;
}
