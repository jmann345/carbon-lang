// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// KNOWN-FAIL: LINK-FAIL methods of different private classes have the same Carbon symbol
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   71
//   71
//   81
//   81
//
// Each library has its own private Worker. Both instantiations of its
// generic function must call the Flip defined on that Worker.

import Core library "io";
import library "a";
import library "b";
import Cpp;

inline Cpp '''c++
extern "C" int Apply(Carbon::Pair (*op)(Carbon::Pair)) noexcept {
  auto p = op(Carbon::Make());
  return p.a * 10 + p.b;
}
''';

fn Run() {
  Core.Print(InvokeA(true));
  Core.Print(InvokeA(3 as i32));
  Core.Print(InvokeB(true));
  Core.Print(InvokeB(3 as i32));
}
