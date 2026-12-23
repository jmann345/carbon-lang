// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// KNOWN-FAIL: RUN-FAIL a Carbon function that returns a C++ struct crashes when C++ calls it through a function pointer
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   57
//
// C++ calls a Carbon function through a pointer whose type says that it returns
// a struct.

import Core library "io";
import Cpp inline '''c++
struct Big { int a; int b; long c; };
using MakeFn = Big (*)(int);
inline Big MakeBig(int a, int b) { return {a, b, 9}; }
inline int Call(MakeFn make) {
  Big big = make(5);
  return big.a * 10 + big.b;
}
''';

fn Make(x: i32) -> Cpp.Big { return Cpp.MakeBig(x, 7); }

fn Run() -> i32 {
  Core.Print(Cpp.Call(Make));
  return 0;
}
