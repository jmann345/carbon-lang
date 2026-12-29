// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: OUTPUT-MISMATCH discarding a by-copy result skips both the enum and adapter destructors
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   11
//   12
//   20
//
// Discarding an initializing expression must destroy its result immediately.
// Both functions return by copy. The adapter has the same problem as the enum.

import Core library "io";
import Cpp inline '''c++
enum class Tag : int { Value = 11 };
''';

impl Cpp.Tag as Core.DestroyImpl {
  fn Op(ref self) { Core.Print(self as i32); }
}

class Token {
  adapt i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(self as i32); }
  }
}

fn MakeTag() -> Cpp.Tag { return Cpp.Tag.Value; }
fn MakeToken(n: i32) -> Token { return (n + 0) as Token; }

fn Run() {
  MakeTag();
  MakeToken(12);
  Core.Print(20);
}
