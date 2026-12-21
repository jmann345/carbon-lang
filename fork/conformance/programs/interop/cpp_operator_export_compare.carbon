// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — exporting Carbon operator overloads into C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   101
//
// A Carbon class's `Core.EqWith` and `Core.OrderedWith` impls are exported to
// an `inline Cpp` block, where C++ applies `==` and `<`; Carbon reads the
// results back through `Cpp.`.

import Core library "io";
import Cpp;

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.EqWith(Meters) {
  fn Equal(self, other: Meters) -> bool { return self.value == other.value; }
}

impl Meters as Core.OrderedWith(Meters) {
  fn Less(self, other: Meters) -> bool { return self.value < other.value; }
  fn LessOrEquivalent(self, other: Meters) -> bool {
    return self.value <= other.value;
  }
  fn Greater(self, other: Meters) -> bool { return self.value > other.value; }
  fn GreaterOrEquivalent(self, other: Meters) -> bool {
    return self.value >= other.value;
  }
}

inline Cpp '''
inline int CompareMetersInCpp() {
  Carbon::Meters a = Carbon::Meters::Make(3);
  Carbon::Meters b = Carbon::Meters::Make(5);
  // The exported impls must surface as operator== and operator< here.
  return 100 * (a == Carbon::Meters::Make(3)) + 10 * (b < a) + (a < b);
}
''';

fn Run() -> i32 {
  Core.Print(Cpp.CompareMetersInCpp());
  return 0;
}
