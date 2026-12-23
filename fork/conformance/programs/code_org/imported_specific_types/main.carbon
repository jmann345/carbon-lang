// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   3
//   5
//   6
//   10
//   7
//   8
//
// This file has a vtable of `Vec(i32)`. The functions in it use `Entry(i32)`
// and `Range`, which this file never names.

import Core library "io";
import library "vec";

// The first use of `Vec(i32)` in this file imports what the library has formed.
fn ConstantSize() -> i32 { return constant.size; }

fn SizeOf(vec: Vec(i32)) -> i32 { return vec.Size(); }

class Fixed {
  extend base: Vec(i32);
  override fn Size(unused self) -> i32 { return 10; }
}

fn Run() {
  Core.Print(ConstantSize());
  Core.Print(SizeOf(constant));
  var made: Vec(i32) = MakeVec(5);
  Core.Print(SizeOf(made));
  Core.Print(AtOne(&made));
  var fixed: Fixed = {.base = {.size = 6}};
  Core.Print(SizeOf(fixed));
  Core.Print(AtOne(&fixed));
  var own: Vec(i32) = {.size = 7};
  Core.Print(AtOne(&own));
}
