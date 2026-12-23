// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes on a field of the class that a generic adapter in a tuple adapts
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   4
//   5
//
// An object of an adapter converts with `as` to the class that it adapts
// (docs/design/classes.md, "Adapter classes"), also if the adapter is generic
// and the object is an element of a tuple.

import Core library "io";

class C { var id: i32; var padding: i64; }
class Adapter(T: type) { adapt T; }

fn Get(a: Adapter(C)) -> i32 { return (a as C).id; }

fn Run() -> i32 {
  let c: C = {.id = 4, .padding = 0};
  Core.Print(Get(c as Adapter(C)));
  var pair: (Adapter(C), i32) =
      (({.id = 5, .padding = 0} as C) as Adapter(C), 6);
  Core.Print((pair.0 as C).id);
  return 0;
}
