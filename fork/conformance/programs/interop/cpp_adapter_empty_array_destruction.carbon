// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: OUTPUT-MISMATCH C++ skips destructors in arrays of an adapter of an empty struct
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   4
//
// Count each array separately. The adapter has its own destructor even
// though the adapted struct has no fields.

import Core library "io";
import Cpp;

var drops: i32 = 0;
class X {
  adapt {};
  impl as Core.DestroyImpl {
    fn Op(unused ref self) { drops += 1; }
  }
}

inline Cpp '''c++
void Local() { Carbon::X a[3]; }
void Heap(int n) { delete[] new Carbon::X[n]; }
''';

fn Run() {
  Cpp.Local();
  Core.Print(drops);
  drops = 0;
  Cpp.Heap(4);
  Core.Print(drops);
}
