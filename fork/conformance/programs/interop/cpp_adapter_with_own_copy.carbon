// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: OUTPUT-MISMATCH C++ takes an adapter with a copy operation of its own for an empty class, so it doesn't get the bytes of the object
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//
// A C++ local variable that a Carbon function returns has the value of that
// object, also if its class is an adapter with a `Core.Copy` of its own. No
// object is copied here.

import Core library "io";
import Cpp;

class Value { var v: i32; }
class Adapter {
  adapt Value;
  impl as Core.Copy {
    fn Op(self) -> Self {
      return ({.v = (self as Value).v + 100} as Value) as Adapter;
    }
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
