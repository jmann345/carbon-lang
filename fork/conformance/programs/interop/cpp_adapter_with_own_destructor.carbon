// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: OUTPUT-MISMATCH C++ takes an adapter with a destructor of its own for an empty class, so it doesn't get the bytes of the object
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   103
//
// A C++ local variable that a Carbon function returns has the value of that
// object, and is destroyed once, also if its class is an adapter with a
// destructor of its own.

import Core library "io";
import Cpp;

class Value { var v: i32; }
class Adapter {
  adapt Value;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(100 + (self as Value).v); }
  }
}

fn Make(v: i32) -> Adapter { return ({.v = v} as Value) as Adapter; }
fn Print(p: Adapter*) { Core.Print((*p as Value).v); }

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
