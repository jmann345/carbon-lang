// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: OUTPUT-MISMATCH C++ copies the bytes of an object and doesn't call the `Core.Copy` of its class
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   101
//
// A copy that C++ makes of a Carbon object is the one that the `Core.Copy` of its
// class makes, as in Carbon, also if the class is an adapter.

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

fn Print(p: Adapter*) { Core.Print((*p as Value).v); }

inline Cpp '''c++
inline void CopyAndPrint(Carbon::Adapter* p) {
  Carbon::Adapter copy = *p;
  Carbon::Print(&copy);
}
''';

fn Run() {
  var adapter: Adapter = ({.v = 1} as Value) as Adapter;
  Cpp.CopyAndPrint(&adapter);
}
