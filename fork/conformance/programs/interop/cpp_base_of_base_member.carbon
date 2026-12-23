// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//
// C++ code names a base class of the C++ base class of a Carbon class, to use the
// field that the C++ base class hides.

import Core library "io";
import Cpp inline '''
struct Top { int x = 7; };
struct Mid : Top { int x = 8; };
''';

class Val {
  extend base: Cpp.Mid;
  var v: i32;
}

inline Cpp '''
int Use() {
  Carbon::Val v;
  return v.Top::x;
}
''';

fn Run() -> i32 {
  Core.Print(Cpp.Use());
  return 0;
}
