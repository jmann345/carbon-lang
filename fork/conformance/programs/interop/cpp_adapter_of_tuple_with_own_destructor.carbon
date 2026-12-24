// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: OUTPUT-MISMATCH C++ doesn't destroy an adapter of a tuple type that has a `Core.DestroyImpl` of its own
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   103
//
// A C++ local variable that a Carbon function returns is destroyed once, also if
// its class adapts a tuple type for which the program has a destructor.

import Core library "io";
import Cpp;

class Value { var v: i32; }
impl (Value, i32) as Core.DestroyImpl {
  fn Op(ref self) { Core.Print(100 + self.0.v); }
}
class Adapter { adapt (Value, i32); }

fn MakeTuple(v: i32) -> (Value, i32) { return ({.v = v}, 5); }
fn Make(v: i32) -> Adapter { return MakeTuple(v) as Adapter; }
fn Print(p: Adapter*) { Core.Print((*p as (Value, i32)).0.v); }

inline Cpp '''c++
inline void MakeAndPrint() {
  Carbon::Adapter adapter = Carbon::Make(3);
  Carbon::Print(&adapter);
}
''';

fn Run() -> i32 {
  Cpp.MakeAndPrint();
  return 0;
}
