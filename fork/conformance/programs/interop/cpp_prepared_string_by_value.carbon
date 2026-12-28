// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// KNOWN-FAIL: OUTPUT-MISMATCH a string argument causes the ticket to be destroyed twice
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   142
//   42
//   1
//
// A string passed by value supplies the increment. The only Ticket
// destroyed must be the one that Take updated. A second object would
// print 138 for the unmodified factory result.

import Core library "io";
import Cpp;

var drops: i32 = 0;

class Ticket {
  var id: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) {
      Core.Print(100 + self.id);
      drops += 1;
    }
  }
}

fn Make(n: i32) -> Ticket { return {.id = n}; }

inline Cpp '''c++
#include <string>
inline std::string Label() { return "step"; }

int Take(std::string label, Carbon::Ticket t) noexcept {
  t.id += static_cast<int>(label.size());
  return t.id;
}
''';

fn Call() -> i32 { return Cpp.Take(Cpp.Label(), Make(38)); }

fn Run() -> i32 {
  Core.Print(Call());
  Core.Print(drops);
  return 0;
}
