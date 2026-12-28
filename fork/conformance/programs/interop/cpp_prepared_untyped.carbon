// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// KNOWN-FAIL: OUTPUT-MISMATCH a class initialized from a struct literal in a by-value C++ argument is destroyed twice
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   102
//   1102
//
// The expected parameter type supplies the type of the literal.

import Core library "io";
import Cpp;

class Part {
  var id: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(1000 + self.id); }
  }
}
class Ticket { var part: Part; }

inline Cpp '''c++
int Take(Carbon::Ticket t) noexcept {
  t.part.id += 100;
  return t.part.id;
}
''';

fn Run() {
  Core.Print(Cpp.Take({.part = {.id = 2}}));
}
