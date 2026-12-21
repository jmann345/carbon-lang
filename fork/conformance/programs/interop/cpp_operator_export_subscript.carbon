// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — exporting Carbon operator overloads into C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   42
//
// A Carbon class's `Core.IndexWith` impls are exported to an `inline Cpp`
// block, where C++ applies `[]` to an object, including a `const` one. A ramp
// starting at 30 gives 40 at index 10, and indexing with `true` gives 2, so
// the sum is 42.

import Core library "io";
import Cpp;

class Ramp {
  var start: i32;
  fn Make(n: i32) -> Ramp { return {.start = n}; }
}

impl Ramp as Core.IndexWith(i32) where .ElementType = i32 {
  fn At(self, i: i32) -> i32 { return self.start + i; }
}

impl Ramp as Core.IndexWith(bool) where .ElementType = i32 {
  fn At(unused self, b: bool) -> i32 { return if b then 2 else 0; }
}

inline Cpp '''
inline int IndexRampInCpp() {
  const Carbon::Ramp r = Carbon::Ramp::Make(30);
  // The exported impls must surface as two operator[] overloads here.
  return r[10] + r[true];
}
''';

fn Run() -> i32 {
  Core.Print(Cpp.IndexRampInCpp());
  return 0;
}
