// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
//
// C++ code uses a bit-field of a C++ base class through a Carbon class. Carbon
// does not support bit-fields, but only C++ names this one.

import Core library "io";
import Cpp inline '''
struct Flags {
  int ready : 1;
  int count : 7;
  void SetCount(int n) { count = n; }
};
''';

class Val {
  extend base: Cpp.Flags;
  var v: i32;
}

inline Cpp '''
int Use() {
  Carbon::Val v;
  v.count = 5;
  return v.count;
}
''';

fn Run() -> i32 {
  Core.Print(Cpp.Use());
  return 0;
}
