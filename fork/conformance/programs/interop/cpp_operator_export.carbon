// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — exporting Carbon operator overloads into C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   42
//
// A Carbon class with a `Core.AddWith` operator impl is exported into an
// `inline Cpp` block where C++ applies `operator+` symbolically; Carbon then
// reads the result back through `Cpp.` so the round trip is observable at
// runtime.

import Core library "io";
import Cpp;

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.AddWith(Meters) where .Result = Meters {
  fn Op(self, other: Meters) -> Meters {
    return Meters.Make(self.value + other.value);
  }
}

inline Cpp '''
inline int AddMetersInCpp() {
  Carbon::Meters a = Carbon::Meters::Make(30);
  Carbon::Meters b = Carbon::Meters::Make(12);
  // The exported Carbon Core.AddWith impl must surface as operator+ here.
  return (a + b).value;
}
''';

fn Run() -> i32 {
  Core.Print(Cpp.AddMetersInCpp());
  return 0;
}
