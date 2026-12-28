// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// KNOWN-FAIL: COMPILE-FAIL a generic choice stores its payload as bytes and rejects a class
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   4
//
// The payload of a generic choice can be a class too (docs/design/unions.md,
// "Relationship to choice types").

import Core library "io";

class Point {
  var n: i32;
  impl as Core.Copy { fn Op(self) -> Self { return {.n = self.n}; } }
}

choice Maybe(T: Core.Copy) { Some(value: T), None }

fn Run() {
  var p: Point = {.n = 4};
  var m: Maybe(Point) = Maybe(Point).Some(p);
  match (m) {
    case .Some(q: Point) => { Core.Print(q.n); }
    case .None => {}
  }
}
