// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// COMPILE-ARGS: --share-cpp-ast
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1006
//   6
//   7
//   1007

// Both files call the same specialization. A destroys its parameter before
// returning 6. Run prints 7 before its parameter is destroyed.
import Core library "io";
import Cpp inline '''c++
#ifndef TICKET_TAKE
#define TICKET_TAKE
template <class T> int Take(T t) {
  t.id += 5;
  return t.id;
}
#endif
''';
import library "a";

fn Run() {
  Core.Print(A());
  Core.Print(Cpp.Take(Make(2)));
}
