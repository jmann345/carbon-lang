// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: generic functions and types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   47
//   9
//   11
//   107
//   21
//
// A generic can use what an interface of its parameter requires directly: two
// requirements at once, an `extend require impls` whose names are found
// directly, a parameterized interface, a call to another generic that uses the
// next requirement, and two interfaces that require each other
// (docs/design/generics/details.md, "Interface requiring other interfaces" and
// "Observing interface requirements").

import Core library "io";

interface Shape { fn Sides(self) -> i32; }
interface Named { fn Id(self) -> i32; }
interface Shaded { require impls Shape; }
interface Fancy { require impls Shaded & Named; }
interface Base { fn B(self) -> i32; }
interface Ext { extend require impls Base; }
interface P(T: type) { fn Get(self) -> T; }
interface Q { require impls P(i32); }
interface Second;
interface First { fn FA(self) -> i32; require impls Second; }
interface Second { fn FB(self) -> i32; require impls First; }

class Square {
  impl as Shape { fn Sides(unused self) -> i32 { return 4; } }
  impl as Shaded {}
  impl as Named { fn Id(unused self) -> i32 { return 7; } }
  impl as Fancy {}
  impl as Base { fn B(unused self) -> i32 { return 9; } }
  impl as Ext {}
  impl as P(i32) { fn Get(unused self) -> i32 { return 11; } }
  impl as Q {}
  impl as First;
  impl as Second;
  impl as First { fn FA(unused self) -> i32 { return 1; } }
  impl as Second { fn FB(unused self) -> i32 { return 2; } }
}

fn SidesOf[T: Shape](x: T) -> i32 { return x.Sides(); }
fn Nested[T: Shaded](x: T) -> i32 { return SidesOf(x); }
fn ViaFancy[T: Fancy](x: T) -> i32 { return Nested(x) * 10 + x.(Named.Id)(); }
fn ViaExt[T: Ext](x: T) -> i32 { return x.B(); }
fn ViaQ[T: Q](x: T) -> i32 { return x.(P(i32).Get)(); }
fn IdOf[T: Named](x: T) -> i32 { return x.Id(); }
fn Twice[T: Fancy](x: T) -> i32 { return IdOf(x) + 100; }
fn ViaFirst[T: First](x: T) -> i32 { return x.(Second.FB)() * 10 + x.(First.FA)(); }
fn ViaSecond[T: Second](x: T) -> i32 { return ViaFirst(x); }

fn Run() -> i32 {
  let s: Square = {};
  Core.Print(ViaFancy(s));
  Core.Print(ViaExt(s));
  Core.Print(ViaQ(s));
  Core.Print(Twice(s));
  Core.Print(ViaSecond(s));
  return 0;
}
