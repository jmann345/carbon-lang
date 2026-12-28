// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   11311
//   22322
//   1
//   2
//   31
//   32
//   1
//   2
//   1
//   2
//
// Two libraries have private functions of the same names. C++ code calls each
// through an alias, first in a file for each library, and then in this file for
// both. A thunk for C++ belongs to the function that it calls. This has to hold
// without inlining, too.

import Core library "io";
import Cpp;
import library "a";
import library "b";
import library "pair";
import library "use_a";
import library "use_b";

inline Cpp '''c++
inline Carbon::Pair MakePair() {
  Carbon::Pair pair;
  pair.x = 10;
  pair.y = 20;
  return pair;
}
inline int CallFA() { return Carbon::F_a(); }
inline int CallFB() { return Carbon::F_b(); }
inline int CallSumA() { return Carbon::Sum_a(MakePair()); }
inline int CallSumB() { return Carbon::Sum_b(MakePair()); }
inline int CallGenericA() { return Carbon::Generic_a(1); }
inline int CallGenericB() { return Carbon::Generic_b(1); }
inline int CallPointer(int (*function)()) { return function(); }
''';

fn Run() -> i32 {
  Core.Print(CallAllA());
  Core.Print(CallAllB());
  Core.Print(Cpp.CallFA());
  Core.Print(Cpp.CallFB());
  Core.Print(Cpp.CallSumA());
  Core.Print(Cpp.CallSumB());
  Core.Print(Cpp.CallGenericA());
  Core.Print(Cpp.CallGenericB());
  Core.Print(Cpp.CallPointer(F_a));
  Core.Print(Cpp.CallPointer(F_b));
  return 0;
}
