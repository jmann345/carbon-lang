// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// KNOWN-FAIL: OUTPUT-MISMATCH the destructor of a generic Carbon class misses the update to the C++ parameter
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   111
//   11
//   1
//
// The Carbon destructor of Box(i32) must see the write to Box<int>.
// A single destruction of the original id would still be wrong.

import Core library "io";
import Cpp;

var destroyed: i32 = 0;

class Box(T: type) {
  var id: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) {
      Core.Print(100 + self.id);
      destroyed += 1;
    }
  }
}

fn Make(n: i32) -> Box(i32) { return {.id = n}; }

inline Cpp '''c++
int Take(Carbon::Box<int> t) noexcept {
  t.id += 10;
  return t.id;
}
''';

fn Call() -> i32 {
  return Cpp.Take(Make(1));
}

fn Run() -> i32 {
  Core.Print(Call());
  Core.Print(destroyed);
  return 0;
}
