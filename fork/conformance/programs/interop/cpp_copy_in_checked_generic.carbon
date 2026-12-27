// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: C++ interop — importing C++ templates, instantiating on Carbon types
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes on a copy of a C++ object if a checked generic in the file copies one too
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   8
//
// A checked generic can copy a C++ object, whose type it knows, with the copy
// constructor (docs/design/interoperability/README.md).

import Core library "io";
import Cpp;

inline Cpp '''c++
struct Number {
  Number(int n) : n(n) {}
  Number(const Number& other) : n(other.n) {}
  int n;
};
''';

fn CopyInGeneric[T: type](unused x: T, number: Cpp.Number*) -> i32 {
  var copy: Cpp.Number = *number;
  return copy.n + 1;
}
fn Copy(number: Cpp.Number*) -> i32 {
  var copy: Cpp.Number = *number;
  return copy.n;
}

fn Run() -> i32 {
  var number: Cpp.Number = Cpp.Number.Number(7);
  Core.Print(Copy(&number));
  Core.Print(CopyInGeneric(true, &number));
  return 0;
}
