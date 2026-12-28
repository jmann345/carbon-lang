// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// KNOWN-FAIL: OUTPUT-MISMATCH C++ gives a complete empty Carbon class size zero, and its live parameters can share an address
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   1
//   2
//
// A complete C++ object occupies at least one byte. The parameters of
// Distinct are two such objects, alive at the same time.

import Core library "io";
import Cpp;

var drops: i32 = 0;
class E {
  impl as Core.DestroyImpl {
    fn Op(unused ref self) { drops += 1; }
  }
}

fn Make() -> E { return {}; }

inline Cpp '''c++
int HasSpace() { return sizeof(Carbon::E) > 0; }
int Distinct(Carbon::E e, Carbon::E f) { return &e != &f; }
''';

fn Run() {
  Core.Print(Cpp.HasSpace());
  Core.Print(Cpp.Distinct(Make(), Make()));
  Core.Print(drops);
}
