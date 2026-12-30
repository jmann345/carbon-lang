// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// COMPILE-ARGS: --clang-arg=-std=c++20
// KNOWN-FAIL: OUTPUT-MISMATCH C++ copies Packet's bytes instead of calling Packet's Core.Copy
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   7
//   3
//
// No Record exists in the row. Copying the whole Packet must still call
// its own copy, even when the active alternative stores only an integer.
// Replacing the row with an integer gives the same wrong result. The
// empty row made this program possible but does not cause the wrong copy.

import Core library "io";
import Cpp;

class Node { var n: i32; }
alias Record = {.p: Node*, .count: i32};

union Bits {
  var rows: array(Record, 0);
  var number: i32;
}

choice Packet { Hold(value: Bits), Number(n: i32) }

impl Record as Core.Copy {
  fn Op(self) -> Self {
    Core.Print(999);
    return {.p = self.p, .count = self.count + 3};
  }
}

impl Packet as Core.Copy {
  fn Op(unused self) -> Self { return Packet.Number(7); }
}

fn Observe(p: Packet*) -> i32 {
  match (*p) {
    case .Number(n: i32) => { return n; }
    default => { return -1; }
  }
  return -2;
}

inline Cpp '''c++
using Wire = Carbon::Packet;
inline int Read(Wire* p) {
  Wire copy = *p;
  return Carbon::Observe(&copy);
}
''';

fn Run() {
  var src: Packet = Packet.Number(3);
  Core.Print(Cpp.Read(&src));
  var copy: Packet = src;
  Core.Print(Observe(&copy));
  Core.Print(Observe(&src));
}
