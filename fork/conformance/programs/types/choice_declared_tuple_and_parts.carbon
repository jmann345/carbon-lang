// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// EXPECT-EXIT: 42
// EXPECT-STDOUT:
//   141
//   10
//   -42
//   20
//   -41

import Core library "io";

class Tag { var n: i32; }

impl (Tag*, i32) as Core.Copy {
  fn Op(self) -> Self {
    Core.Print(100 + self.0->n + self.1);
    return (self.0, self.1 + 1);
  }
}

impl (Tag*, i32) as Core.DestroyImpl {
  fn Op(ref self) { Core.Print(-(self.0->n + self.1)); }
}

choice Split(T: Core.Copy & Core.Destroy) { Full(p: T, k: i32), Empty }
choice Single(T: Core.Copy & Core.Destroy) { Full(v: T), Empty }

fn Keep[T: Core.Copy & Core.Destroy](value: T) {
  var unused owned: Single(T) = Single(T).Full(value);
  var unused empty: Single(T) = Single(T).Empty;
  Core.Print(10);
}

fn Run() -> i32 {
  Split(Tag*) as Core.TrivialDestroy;
  var tag: Tag = {.n = 40};
  var unused split: Split(Tag*) = Split(Tag*).Full(&tag, 1);
  var pair: (Tag*, i32) = (&tag, 1);
  Keep(pair);
  Core.Print(20);
  return pair.0->n + pair.1 + 1;
}
