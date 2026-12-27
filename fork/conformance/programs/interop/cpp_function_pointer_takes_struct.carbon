// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   34
//   78
//
// A stored function pointer must name the same function that C++ sees by
// name, even when the two languages pass a small struct differently.

import Core library "io";
import Cpp inline '''c++
struct Pair { int a; int b; };
using ReadFn = int (*)(Pair);
inline Pair MakePair(int a, int b) { return {a, b}; }
inline int Call(ReadFn read) { return read({3, 4}); }
''';

fn Read(p: Cpp.Pair) -> i32 { return p.a * 10 + p.b; }

inline Cpp '''c++
inline int IsRead(ReadFn read) { return read == &Carbon::Read; }
''';

fn Run() {
  let read: Cpp.ReadFn = Read;
  Core.Print(Cpp.IsRead(read));
  Core.Print(Cpp.Call(read));
  Core.Print(Read(Cpp.MakePair(7, 8)));
}
