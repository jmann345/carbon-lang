// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   205
//   105
//   105
//   105
//   205
//
// Ordinary assignments use AssignWith. An assignment into fresh raw storage
// initializes from the named source, which requires Copy instead.

import Core library "io";

class Item {
  var n: i32;
  impl as Core.Copy {
    fn Op(self) -> Self { return {.n = self.n + 100}; }
  }
  impl as Core.AssignWith(Self) {
    fn Op(ref self, other: Self) { self.n = other.n + 200; }
  }
}

fn Checked[T: Core.Assign & Core.Copy & Core.Destroy](
    ref raw: Core.MaybeUnformed(T), source: T) {
  raw unsafe as T = source;
}

fn Template[template T: Core.Assign & Core.Copy & Core.Destroy](
    ref raw: Core.MaybeUnformed(T), source: T) {
  raw unsafe as T = source;
}

fn Set[T: Core.Assign](ref dst: T, source: T) { dst = source; }

fn Run() -> i32 {
  var source: Item = {.n = 5};
  var live: Item = {.n = 1};
  live = source;
  Core.Print(live.n);
  var raw: Core.MaybeUnformed(Item);
  raw unsafe as Item = source;
  Core.Print((raw unsafe as Item).n);
  Core.SelfDestruct(ref (raw unsafe as Item));
  Checked(ref raw, source);
  Core.Print((raw unsafe as Item).n);
  Core.SelfDestruct(ref (raw unsafe as Item));
  Template(ref raw, source);
  Core.Print((raw unsafe as Item).n);
  Core.SelfDestruct(ref (raw unsafe as Item));
  Set(ref live, source);
  Core.Print(live.n);
  return 0;
}
