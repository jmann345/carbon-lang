// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// KNOWN-FAIL: OUTPUT-MISMATCH an object of type `partial T` is destroyed without the `Core.DestroyImpl` of `T`
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   -4
//   -3
//   -2
//
// The destruction of `partial T` is that of `T` (docs/design/values.md).

import Core library "io";

base class Shape {
  var n: i32;
  fn Make(n: i32) -> partial Self { return {.n = n}; }
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.n); } }
}

fn Run() {
  var parts: {.part: partial Shape, .whole: Shape} =
      {.part = Shape.Make(2), .whole = Shape.Make(3)};
  var part: partial Shape = Shape.Make(4);
  Core.Print(parts.whole.n);
}
