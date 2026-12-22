// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// KNOWN-FAIL: COMPILE-FAIL a generic with `T: Derived` cannot use what `Derived` requires with `require impls Base`
// EXPECT-EXIT: 44
//
// A `T` that implements an interface also implements the interfaces that it
// requires, so a generic function can use them
// (docs/design/generics/details.md, "Interface requiring other interfaces").

interface Shape { fn Sides(self) -> i32; }

interface Shaded { require impls Shape; }

class Square {
  impl as Shape { fn Sides(unused self) -> i32 { return 4; } }
  impl as Shaded {}
}

fn SidesOf[T: Shape](x: T) -> i32 { return x.Sides(); }

fn Both[T: Shaded](x: T) -> i32 { return 10 * SidesOf(x) + x.(Shape.Sides)(); }

fn Run() -> i32 {
  let square: Square = {};
  return Both(square);
}
