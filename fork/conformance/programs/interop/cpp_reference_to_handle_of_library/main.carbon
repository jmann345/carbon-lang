// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: COMPILE-FAIL a call from Carbon with a reference to a class that a library only declares stops the compiler: "Attempting to emit call to inexact function"
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   20
//
// A reference to an object needs no definition of its class, in C++ and in Carbon.

import Core library "io";
import library "ticket";
import Cpp;

inline Cpp '''c++
inline int GetPrice(Carbon::Ticket& t) { return Carbon::Price(&t); }
''';

fn Run() {
  let t: Ticket* = Issue();
  Core.Print(Cpp.GetPrice(ref *t));
}
