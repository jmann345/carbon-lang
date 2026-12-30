// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// COMPILE-ARGS: --clang-arg=-std=c++20
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   3
//   3
//
// Only the absent row element has a user copy. C++ and Carbon must
// preserve the number without calling Record's copy.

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
