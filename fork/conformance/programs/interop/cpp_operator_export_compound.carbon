// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — exporting Carbon operator overloads into C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   42
//
// A Carbon class's `Core.AddAssignWith` and `Core.MulAssignWith` impls are
// exported to an `inline Cpp` block, where C++ applies `+=` and `*=` to an
// object; Carbon reads the result back through `Cpp.`.

import Core library "io";
import Cpp;

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.AddAssignWith(i32) {
  fn Op(ref self, n: i32) { self.value += n; }
}

impl Meters as Core.MulAssignWith(i32) {
  fn Op(ref self, n: i32) { self.value *= n; }
}

inline Cpp '''
inline int UpdateMetersInCpp() {
  Carbon::Meters m = Carbon::Meters::Make(5);
  // The exported impls must surface as operator+= and operator*= here.
  m += 2;
  m *= 6;
  return m.value;
}
''';

fn Run() -> i32 {
  Core.Print(Cpp.UpdateMetersInCpp());
  return 0;
}
