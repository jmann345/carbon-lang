// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// KNOWN-FAIL: OUTPUT-MISMATCH the result of a C++ factory returning a const Carbon object is destroyed twice when passed by value
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   103
//   1103
//
// The returned object is fresh even with a top-level const.

import Core library "io";
import Cpp;

class Part {
  var id: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(1000 + self.id); }
  }
}
class Ticket { var part: Part; }

fn Make(n: i32) -> Ticket {
  returned var t: Ticket = {.part = {.id = n}};
  return var;
}

inline Cpp '''c++
inline const Carbon::Ticket KMake(int n) noexcept { return Carbon::Make(n); }
int Take(Carbon::Ticket t) noexcept {
  t.part.id += 100;
  return t.part.id;
}
''';

fn Run() {
  Core.Print(Cpp.Take(Cpp.KMake(3)));
}
