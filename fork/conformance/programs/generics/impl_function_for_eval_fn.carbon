// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   3
//   4
//   5
//
// A function of an impl can have another return type than the interface declares,
// also if one of the two is an `eval fn` (docs/design/metaprogramming.md). If the
// function of the impl is one, its result can be the bound of an array.

import Core library "io";

class Source {}

interface BothEval { eval fn Get() -> i64; }
impl Source as BothEval { eval fn Get() -> i32 { return 3; } }

interface ImplEval { fn Get() -> i64; }
impl Source as ImplEval { eval fn Get() -> i32 { return 4; } }

interface InterfaceEval { eval fn Get() -> i64; }
impl Source as InterfaceEval { fn Get() -> i32 { return 5; } }

fn Run() -> i32 {
  let numbers: array(i32, Source.(BothEval.Get)()) = (1, 2, 3);
  Core.Print(numbers[2]);
  let both: i64 = Source.(BothEval.Get)();
  Core.Print(both as i32);
  let in_impl: i64 = Source.(ImplEval.Get)();
  Core.Print(in_impl as i32);
  let in_interface: i64 = Source.(InterfaceEval.Get)();
  Core.Print(in_interface as i32);
  return 0;
}
