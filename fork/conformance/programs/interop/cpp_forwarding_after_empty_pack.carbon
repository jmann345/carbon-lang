// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — importing/calling C++ functions and methods
// KNOWN-FAIL: OUTPUT-MISMATCH with two packs the forwarding reference binds to a converted pointer copy
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//
// The first pack is empty. The second contains the reference to p, so
// assigning to that parameter must update p in the caller.

import Core library "io";
import Cpp inline '''c++
template <typename... Prefix, typename... Pointers>
void Rebind(Prefix&&..., int& target, Pointers&&... pointers) {
  ((pointers = &target), ...);
}
''';

fn Run() {
  var a: i32 = 1;
  var b: i32 = 2;
  var p: i32* = &a;
  Cpp.Rebind(ref b, ref p);
  Core.Print(*p);
}
