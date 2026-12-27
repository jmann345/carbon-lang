// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// KNOWN-FAIL: OUTPUT-MISMATCH the method thunk destroys a second copy of its Carbon argument
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   115
//   15
//   1
//
// The method uses the receiver to update the parameter.
// The parameter's destructor must see that update.

import Core library "io";
import Cpp;

var destroyed: i32 = 0;

class Ticket {
  var id: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) {
      Core.Print(100 + self.id);
      destroyed += 1;
    }
  }
}

fn Make(n: i32) -> Ticket { return {.id = n}; }

inline Cpp '''c++
struct S {
  int delta;
  int M(Carbon::Ticket t) noexcept {
    t.id += delta;
    return t.id;
  }
};
inline S Source() { return {10}; }
''';

fn Call() -> i32 {
  var s: Cpp.S = Cpp.Source();
  return s.M(Make(5));
}

fn Run() -> i32 {
  Core.Print(Call());
  Core.Print(destroyed);
  return 0;
}
