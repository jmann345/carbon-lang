// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// KNOWN-FAIL: OUTPUT-MISMATCH the by-value parameter skips the named ticket's Core.Copy operation
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1003
//   -113
//   113
//   3
//   -3
//
// A named argument initializes a private C++ parameter through Core.Copy.
// Take changes the copy from 103 to 113. Each destructor prints the
// negated final value of its own object.

import Core library "io";
import Cpp;

class Ticket {
  var id: i32;
  impl as Core.Copy {
    fn Op(self) -> Self {
      Core.Print(1000 + self.id);
      return {.id = self.id + 100};
    }
  }
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-self.id); }
  }
}

inline Cpp '''c++
inline int Take(Carbon::Ticket t) noexcept {
  t.id += 10;
  return t.id;
}
''';

// The new ticket lives through the return statement of Call.
fn Call(t: Ticket*) -> i32 { return Cpp.Take(*t); }

fn Run() {
  var original: Ticket = {.id = 3};
  let result: i32 = Call(&original);
  Core.Print(result);
  Core.Print(original.id);
}
