// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: C++ interop — exporting Carbon templates/checked generics as C++ templates
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   42
//
// A Carbon generic class with an `i32` parameter is a C++ class template with
// an `int` parameter. Carbon fills a `Buf(3)` and C++ reads it as a
// `Carbon::Buf<3>`, and C++ fills its own `Carbon::Buf<2>`: 40 from the first
// plus 2 from the second gives 42.

import Core library "io";
import Cpp;

class Buf(N: i32) {
  var data: array(i32, N);
}

inline Cpp '''
inline int SumInCpp(const Carbon::Buf<3>* b) {
  static_assert(sizeof(Carbon::Buf<3>) == 3 * sizeof(int));
  Carbon::Buf<2> c;
  c.data[0] = 1;
  c.data[1] = 1;
  return b->data[0] + b->data[1] + b->data[2] + c.data[0] + c.data[1];
}
''';

fn Run() -> i32 {
  var b: Buf(3) = {.data = (10, 10, 20)};
  Core.Print(Cpp.SumInCpp(&b));
  return 0;
}
