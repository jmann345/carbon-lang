// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: OUTPUT-MISMATCH C++ destroys the Carbon owner without calling the Carbon destructor of its enum field
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   7
//   2
//
// C++ destroys the Carbon owner between the two calls to Say. Its enum
// field has no native destructor but has a Carbon one.

import Core library "io";
import Cpp inline '''c++
enum class Tag : int { A = 3, B = 7 };
''';

impl Cpp.Tag as Core.DestroyImpl {
  fn Op(ref self) { Core.Print(self as i32); }
}

class Own {
  var t: Cpp.Tag;
  fn New() -> Own { return {.t = Cpp.Tag.B}; }
}

fn Say(n: i32) { Core.Print(n); }

inline Cpp '''c++
inline void Use() {
  {
    Carbon::Own o = Carbon::Own::New();
    Carbon::Say(1);
  }
  Carbon::Say(2);
}
''';

fn Run() { Cpp.Use(); }
