// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1003
//   -113
//   113
//   3
//   1003
//   113
//   3
//   -113
//   -3
//
// Both calls supply a fresh ticket by writing the copy explicitly.
// In Call the temporary lives to the end of the return statement. In
// Run the second temporary lives to the end of the scope of result.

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

fn Call(t: Ticket*) -> i32 { return Cpp.Take((*t).(Core.Copy.Op)()); }

fn Run() {
  var original: Ticket = {.id = 3};
  Core.Print(Call(&original));
  Core.Print(original.id);
  let result: i32 = Cpp.Take(original.(Core.Copy.Op)());
  Core.Print(result);
  Core.Print(original.id);
}
