// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   4
//   47
//
// A generic can use a requirement of a requirement once it observes the step
// between them (docs/design/generics/details.md, "Observing interface
// requirements").

import Core library "io";

interface Shape { fn Sides(self) -> i32; }
interface Named { fn Id(self) -> i32; }
interface Shaded { require impls Shape; }
interface Fancy { require impls Shaded & Named; }

class Square {
  impl as Shape { fn Sides(unused self) -> i32 { return 4; } }
  impl as Shaded {}
  impl as Named { fn Id(unused self) -> i32 { return 7; } }
  impl as Fancy {}
}

fn SidesOf[T: Shape](x: T) -> i32 { return x.Sides(); }

fn FancySides[T: Fancy](x: T) -> i32 {
  // `Fancy` requires `Shaded` directly, and `Shaded` requires `Shape`.
  observe T impls Shaded;
  return SidesOf(x);
}

fn Combined[T: Fancy](x: T) -> i32 {
  observe T impls Shaded;
  return x.(Shape.Sides)() * 10 + x.(Named.Id)();
}

fn Run() -> i32 {
  let s: Square = {};
  Core.Print(FancySides(s));
  Core.Print(Combined(s));
  return 0;
}
