// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: C++ interop — exporting Carbon templates/checked generics as C++ templates
// KNOWN-FAIL: COMPILE-FAIL C++ cannot call the methods of a generic Carbon class
// EXPECT-EXIT: 42
//
// C++ calls a method of a Carbon generic class. C++ uses the methods of a
// Carbon class as its members, and a specific of a generic class is a C++ class
// too (docs/design/interoperability/README.md, "Using Carbon from C++").

import Cpp;

class Box(T: Core.Copy) {
  var value: T;
  fn Get(self) -> T { return self.value; }
}

fn Make(n: i32) -> Box(i32) { return {.value = n}; }

inline Cpp '''c++
inline int Unbox(int n) { return Carbon::Make(n).Get(); }
''';

fn Run() -> i32 { return Cpp.Unbox(42); }
