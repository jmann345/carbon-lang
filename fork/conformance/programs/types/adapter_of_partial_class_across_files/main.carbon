// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   103
//   104
//   105
//
// The conversion from an adapter of a `partial` class to the class completes the
// object, so a virtual call finds the function of the class
// (docs/design/classes.md, "Partial class type"). The class and its adapters are
// in another file. One adapts another adapter, and one is generic.

import Core library "io";
import library "lib";

fn Print(p: const Shape*) { Core.Print(p->Get()); }

fn Read(shape: Shape) { Core.Print(shape.Get()); }

fn Run() {
  var a: Shape = HoldsPartial.Make(1) as Shape;
  Print(&a);
  var b: Shape = HoldsHolder.Make(2) as Shape;
  Print(&b);
  var c: Square = GenericHolder(i32).Make(3) as Square;
  Print(&c);
  Read(GenericHolder(i32).Make(4) as Shape);
  let d: (Square, i32) = (GenericHolder(bool).Make(5) as Square, 0);
  Read(d.0);
}
