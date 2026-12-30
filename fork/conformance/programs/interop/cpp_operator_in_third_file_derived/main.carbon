// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — exporting Carbon operator overloads into C++
// COMPILE-ARGS: --clang-arg=-std=c++20
// KNOWN-FAIL: COMPILE-FAIL only the file of the `impl` has the operator for an object of a derived class
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   111
//   111

import library "x";
import library "own";
import Core library "io";
import Cpp;

inline Cpp '''c++
struct DerivedX : Carbon::X {};
struct DerivedOwn : Carbon::Own {};

inline int AddDerivedOwn() {
  Carbon::X x;
  x.v = 10;
  DerivedOwn own;
  own.n = 1;
  return x + own;
}

inline int AddToDerivedX() {
  DerivedX x;
  x.v = 10;
  Carbon::Own own;
  own.n = 1;
  return x + own;
}
''';

fn Run() -> i32 {
  Core.Print(Cpp.AddDerivedOwn());
  Core.Print(Cpp.AddToDerivedX());
  return 0;
}
