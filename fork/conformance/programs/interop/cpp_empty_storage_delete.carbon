// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: DIFF-MISMATCH C++ skips the destructors of heap array elements with zero stride
// EXPECT-EXIT: 0
//
// The native C++ oracle checks both a zero bound and a runtime positive
// bound. The count is sampled only after delete[] returns.

import Core library "io";
import Cpp;

var drops: i32 = 0;
class E {
  impl as Core.DestroyImpl {
    fn Op(unused ref self) { drops += 1; }
  }
}

inline Cpp '''c++
inline void Heap(int n) {
  auto* a = new Carbon::E[n];
  delete[] a;
}
''';

fn Run() {
  Cpp.Heap(0);
  Core.Print(drops);
  Cpp.Heap(4);
  Core.Print(drops);
}
