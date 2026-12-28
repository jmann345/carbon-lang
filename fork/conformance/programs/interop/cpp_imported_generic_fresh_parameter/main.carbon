// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// KNOWN-FAIL: LINK-FAIL the imported generic expects the copying wrapper but the local call initializes the parameter directly
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   11
//   111
//   14
//   114
//
// Both calls initialize the C++ parameter directly. The destructor prints
// the updated id once, before Run prints the result of the enclosing call.

import Core library "io";
import library "tickets";
import Cpp;

inline Cpp '''c++
#ifndef TAKE_H_
#define TAKE_H_
extern "C" inline int Take(Carbon::Ticket t) noexcept {
  t.id += 10;
  return t.id + 100;
}
#endif
''';

fn Here(n: i32) -> i32 { return Cpp.Take(Make(n)); }

fn Run() {
  Core.Print(Here(1));
  Core.Print(Via(true, 4));
}
