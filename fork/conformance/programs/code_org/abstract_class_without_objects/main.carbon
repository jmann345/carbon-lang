// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//
// An `abstract fn` has no body (docs/design/classes.md, "Virtual methods"). A program
// can declare a class with one, call the function through a pointer, and extend the
// class, here or in another library, without an object of it or of a class that
// extends it.

import Core library "io";
import library "shapes";

abstract class Local {
  abstract fn Get(self) -> i32;
}
class Circle {
  extend base: Round;
  override fn Area(unused self) -> i32 { return 3; }
  override fn Radius(unused self) -> i32 { return 2; }
}
abstract class OnHolder { extend base: Holder(bool); }

fn Get(local: Local*) -> i32 { return local->Get(); }
fn AreaOfRound(round: Round*) -> i32 { return AreaOf(&round->base); }

fn Run() -> i32 {
  Core.Print(1);
  return 0;
}
