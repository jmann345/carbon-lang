// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes when an object of a generic adapter is initialized from a literal of the class that it adapts
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   4
//   7
//   5
//
// An object converts with `as` between an adapter and the class that it adapts
// (docs/design/classes.md, "Adapters"), also if the adapter is generic. The
// literal initializes the object of the adapter in place, in a variable and in
// an element of a tuple.

import Core library "io";

class C { var id: i32; var padding: i64; }
class Adapter(T: type) { adapt T; }

fn Get(a: Adapter(C)) -> i32 { return (a as C).id; }

fn Run() -> i32 {
  let c: C = {.id = 4, .padding = 0};
  Core.Print(Get(c as Adapter(C)));
  var one: Adapter(C) = ({.id = 7, .padding = 0} as C) as Adapter(C);
  Core.Print((one as C).id);
  var pair: (Adapter(C), i32) =
      (({.id = 5, .padding = 0} as C) as Adapter(C), 6);
  Core.Print((pair.0 as C).id);
  return 0;
}
