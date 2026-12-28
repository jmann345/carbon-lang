// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
//   5
//
// Both casts preserve the identity of the destination. The inner cast
// removes the raw qualifier. No Alias exists until initialization.

import Core library "io";

class Item { var n: i32; }

class Alias {
  adapt Item;
  impl as Core.AssignWith(Self) {
    fn Op(ref self, value: Self) {
      (self as Item).n = 100 + (value as Item).n;
    }
  }
}

impl Alias as Core.Copy {
  fn Op(self) -> Self {
    return ({.n = (self as Item).n} as Item) as Alias;
  }
}

fn Set[template T: type](ref slot: Core.MaybeUnformed(T), v: Alias) {
  (slot unsafe as T) as Alias = v;
}

fn Run() {
  var a: Core.MaybeUnformed(Item);
  var b: Core.MaybeUnformed(Item);
  (a unsafe as Item) as Alias = ({.n = 5} as Item) as Alias;
  Core.Print((a unsafe as Item).n);
  Set(ref b, ({.n = 5} as Item) as Alias);
  Core.Print((b unsafe as Item).n);
}
