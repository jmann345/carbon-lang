// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "shapes";

interface HasId {
  fn Id() -> i32;
}

impl forall [T: type] T as HasId {
  fn Id() -> i32 { return 1; }
}

// Defined in the impl file.
class Hidden;

fn HiddenIdInImplFile() -> i32;
