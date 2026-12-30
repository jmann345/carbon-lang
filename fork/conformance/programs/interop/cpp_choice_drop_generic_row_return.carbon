// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// COMPILE-ARGS: --clang-arg=-std=c++20
// KNOWN-FAIL: OUTPUT-MISMATCH C++ drops a generic Packet without running its Carbon destructor
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   7
//   2
//   7
//   7
//
// The C++ factory result dies between 1 and 2. The two Carbon objects
// die after 2. The zero-length row never copies a Record.

import Core library "io";
import Cpp;

class Node { var n: i32; }
alias Record = {.p: Node*, .count: i32};

union Bits {
  var rows: array(Record, 0);
  var number: i32;
}

choice Packet(T: type) { Hold(value: Bits), Number(n: T) }
alias Wire = Packet(i32);

impl Record as Core.Copy {
  fn Op(self) -> Self {
    Core.Print(999);
    return {.p = self.p, .count = self.count + 3};
  }
}

impl Wire as Core.DestroyImpl {
  fn Op(ref unused self) { Core.Print(7); }
}

fn Make() -> Wire { return Wire.Number(3); }

inline Cpp '''c++
inline void Drop() {
  auto value = Carbon::Make();
  (void)value;
}
''';

fn Run() {
  var unused source: Wire = Make();
  Core.Print(1);
  Cpp.Drop();
  Core.Print(2);
  var unused other: Wire = Make();
}
