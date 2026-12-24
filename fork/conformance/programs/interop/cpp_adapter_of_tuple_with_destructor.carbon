// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: OUTPUT-MISMATCH C++ takes an adapter of a tuple with a destructor in it for an empty class, so it neither gets nor destroys the object
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   103
//
// A C++ local variable that a Carbon function returns has the value of that
// object, and is destroyed once, also if its class adapts a tuple, which has no
// C++ type, with a class with a destructor in it.

import Core library "io";
import Cpp;

class Tracked {
  var v: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(100 + self.v); } }
}
class Adapter { adapt (Tracked, i32); }

fn MakeTuple(v: i32) -> (Tracked, i32) { return ({.v = v}, 5); }
fn Make(v: i32) -> Adapter { return MakeTuple(v) as Adapter; }
fn Print(p: Adapter*) { Core.Print((*p as (Tracked, i32)).0.v); }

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
