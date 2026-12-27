// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 3
// EXPECT-STDOUT:
//   999
//
// An `impl` of `Core.Copy` for one specific of a generic choice type is used
// for copies of that specific, also inside a generic function; another
// specific copies as every choice does (docs/design/generics/details.md,
// "Lookup resolution and specialization").

import Core library "io";

choice Opt(T: type) {
  Some(value: T),
  Gen(n: i32),
  None
}

impl Opt(i32) as Core.Copy {
  fn Op(self) -> Opt(i32) {
    Core.Print(999);
    match (self) {
      case .Gen(n: i32) => { return Opt(i32).Gen(n); }
      default => { return Opt(i32).Gen(1); }
    }
  }
}

fn G[T: type](x: Opt(T)) -> Opt(T) { return x; }

fn Run() -> i32 {
  let a: Opt(i32) = Opt(i32).Some(5);
  let c: Opt(i32) = G(a);
  let e: Opt(bool) = G(Opt(bool).Some(true));
  var r: i32 = 0;
  match (c) {
    case .Gen(unused g: i32) => { r = r + 1; }
    default => {}
  }
  match (e) {
    case .Some(v: bool) => {
      if (v) { r = r + 2; }
    }
    default => {}
  }
  return r;
}
