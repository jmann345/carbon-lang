// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: COMPILE-FAIL the compiler stops at a `CHECK` when it exports a default value of a type that C++ can't copy
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   1
//
// C++ passes the argument, so the default value doesn't matter to the call.

import Core library "io";
import Cpp;

inline Cpp '''c++
struct MoveOnly {
  MoveOnly() = default;
  MoveOnly(MoveOnly&&) = default;
};
''';

fn Take(unused object: Cpp.MoveOnly = {}) -> i32 { return 1; }

inline Cpp '''c++
inline int Call() { return Carbon::Take(MoveOnly()); }
''';

fn Run() {
  Core.Print(Take());
  Core.Print(Cpp.Call());
}
