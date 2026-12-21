// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — exporting Carbon operator overloads into C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   42
//
// A Carbon class's `Core.Negate`, `Core.BitComplement`, `Core.Inc` and
// `Core.Dec` impls are exported to an `inline Cpp` block, where C++ applies
// `-`, `~`, `++` and `--` to an object. From 41, three increments and one
// decrement give 43, negation gives -43, and `~` gives 42; swapping the
// increment and decrement gives 38.

import Core library "io";
import Cpp;

class Bits {
  var value: i32;
  fn Make(n: i32) -> Bits { return {.value = n}; }
}

impl Bits as Core.Negate where .Result = Bits {
  fn Op(self) -> Bits { return {.value = -self.value}; }
}

impl Bits as Core.BitComplement where .Result = i32 {
  fn Op(self) -> i32 { return ^self.value; }
}

impl Bits as Core.Inc {
  fn Op(ref self) { ++self.value; }
}

impl Bits as Core.Dec {
  fn Op(ref self) { --self.value; }
}

inline Cpp '''
inline int UpdateBitsInCpp() {
  Carbon::Bits b = Carbon::Bits::Make(41);
  // The exported impls must surface as operator++, operator--, operator- and
  // operator~ here.
  ++b;
  ++b;
  ++b;
  --b;
  Carbon::Bits n = -b;
  return ~n;
}
''';

fn Run() -> i32 {
  Core.Print(Cpp.UpdateBitsInCpp());
  return 0;
}
