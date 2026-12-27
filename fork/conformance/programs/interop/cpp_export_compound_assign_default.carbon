// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — exporting Carbon operator overloads into C++
// KNOWN-FAIL: COMPILE-FAIL C++ finds no `operator+=` for a Carbon class that has `+` and assignment, though Carbon gives the class the default `+=`
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   12
//
// A Carbon class with `+` and an assignment gets the default `+=`
// (docs/design/assignment.md, "Defaults"), and C++ sees it as the class's
// `operator+=` like any other compound assignment impl.

import Core library "io";
import Cpp;

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.AssignWith(Meters) {
  fn Op(ref self, m: Meters) { self.value = m.value; }
}

impl Meters as Core.AddWith(i32) where .Result = Meters {
  fn Op(self, n: i32) -> Meters { return {.value = self.value + n}; }
}

inline Cpp '''
inline int AddInCpp() {
  Carbon::Meters m = Carbon::Meters::Make(5);
  m += 7;
  return m.value;
}
''';

fn Run() -> i32 {
  Core.Print(Cpp.AddInCpp());
  return 0;
}
