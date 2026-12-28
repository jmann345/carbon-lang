// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: OUTPUT-MISMATCH C++ assigns the bytes, so the old value is not destroyed and the new one is destroyed twice
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   -1
//   100
//   -12
//   -2
//
// An assignment that C++ makes to a Carbon object does what one in Carbon does:
// it copies the right side, destroys the old value and stores the copy
// (docs/design/assignment.md).

import Core library "io";
import Cpp;

class Resource {
  var n: i32;
  impl as Core.Copy { fn Op(self) -> Self { return {.n = self.n + 10}; } }
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.n); } }
}

inline Cpp '''c++
inline void Assign(Carbon::Resource* to, const Carbon::Resource* from) {
  *to = *from;
}
''';

fn Run() -> i32 {
  var from: Resource = {.n = 2};
  var to: Resource = {.n = 1};
  Cpp.Assign(&to, &from);
  Core.Print(100);
  return 0;
}
