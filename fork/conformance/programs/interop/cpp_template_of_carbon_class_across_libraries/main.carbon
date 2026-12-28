// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: COMPILE-FAIL a specialization of a C++ template for a Carbon class can't be used from another library
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
//
// A library's function returns a specialization of a C++ class template for a
// Carbon class. Another file, which declares the same template, uses it.

import Core library "io";
import Cpp inline '''c++
#ifndef HOLDER_H_
#define HOLDER_H_
template <class T> struct Holder { int count; };
#endif
''';
import library "shape";

fn Run() -> i32 {
  Core.Print(GetHolder()->count);
  return 0;
}
