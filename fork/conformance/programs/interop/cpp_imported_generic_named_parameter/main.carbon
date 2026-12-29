// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// KNOWN-FAIL: OUTPUT-MISMATCH the direct call destroys the original ticket as well as the updated C++ parameter
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   -11
//   11
//   -14
//   14
//   4
//   -4
//
// Here initializes the parameter directly. Via must copy a named source
// for the same native declaration. The parameter dies before the source.

import Core library "io";
import library "tickets";
import Cpp;

inline Cpp '''c++
#ifndef PAY_H_
#define PAY_H_
extern "C" inline int Pay(Carbon::Ticket t, const int& delta) noexcept {
  t.id += delta;
  return t.id;
}
#endif
''';

fn Here(n: i32) -> i32 { return Cpp.Pay(Make(n), 10); }

fn Run() {
  Core.Print(Here(1));
  var source: Ticket = Make(4);
  Core.Print(Via(true, source));
  Core.Print(source.id);
}
