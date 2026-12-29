// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// KNOWN-FAIL: OUTPUT-MISMATCH the credit total hides an extra destructor call on the original zero-credit ticket
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   11
//   11
//   14
//   25
//   17
//   42
//   3
//
// The direct call and both instantiations of Via pass a fresh Ticket and a
// reference to the fee. A discarded zero-credit Ticket can leave the
// total unchanged. Count all destructions as well.

import Core library "io";
import library "tickets";
import Cpp;

inline Cpp '''c++
#ifndef COMMIT_H_
#define COMMIT_H_
extern "C" inline int Commit(Carbon::Ticket t, const int& fee) noexcept {
  t.credit = t.amount + fee;
  return t.credit;
}
#endif
''';

fn Here(n: i32) -> i32 { return Cpp.Commit(Make(n), 10); }

fn Run() {
  Core.Print(Here(1));
  Core.Print(Credit());
  Core.Print(InLibrary(4));
  Core.Print(Credit());
  Core.Print(Via(0 as i32, 7));
  Core.Print(Credit());
  Core.Print(Drops());
}
