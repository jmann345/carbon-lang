// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "library";

interface HasId {
  fn Id() -> i32;
}

impl forall [T: type] T as HasId {
  fn Id() -> i32 { return 1; }
}

class Outer(T: type) {
  class Inner {}
}
class Item {}

impl Outer(Item).Inner as HasId {
  fn Id() -> i32 { return 2; }
}

fn IdInLibrary() -> i32 { return Outer(Item).Inner.(HasId.Id)(); }
