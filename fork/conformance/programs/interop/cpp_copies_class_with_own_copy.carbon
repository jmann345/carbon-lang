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
// class makes, as in Carbon.

import Core library "io";
import Cpp;

class Value {
  var v: i32;
  impl as Core.Copy { fn Op(self) -> Self { return {.v = self.v + 100}; } }
}

fn Print(p: Value*) { Core.Print(p->v); }

inline Cpp '''c++
inline void CopyAndPrint(Carbon::Value* p) {
  Carbon::Value copy = *p;
  Carbon::Print(&copy);
}
''';

fn Run() -> i32 {
  var value: Value = {.v = 1};
  Cpp.CopyAndPrint(&value);
  return 0;
}
