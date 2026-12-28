// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: OUTPUT-MISMATCH C++ visits no elements and destroys only one when the array stride is zero
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   3
//
// A C++ range-for visits each live element. Scope exit destroys each once.

import Core library "io";
import Cpp;

var drops: i32 = 0;
class E {
  impl as Core.DestroyImpl {
    fn Op(unused ref self) { drops += 1; }
  }
}

inline Cpp '''c++
inline int Local() {
  Carbon::E a[3];
  int count = 0;
  for (auto& e : a) {
    if (count >= 3 || &e != &a[count]) return -1;
    ++count;
  }
  return count;
}
''';

fn Run() {
  Core.Print(Cpp.Local());
  Core.Print(drops);
}
