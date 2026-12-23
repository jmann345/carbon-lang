// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: OUTPUT-MISMATCH C++ does not run a destructor that the program declares for an array type, for a field of an exported Carbon class
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   100
//   1
//   100
//   8
//
// A destructor that the program declares for an array type runs when an object
// with a field of that type is destroyed, in Carbon and in C++, so C++ does not
// see a trivial destructor (8 and not 7). Every type can have an impl of
// `Core.Destroy` (docs/design/values.md, "`Core.Destroy`"), and a type has
// trivial destruction only if all of its subobjects use the default one
// ("Trivial destruction").

import Core library "io";
import Cpp;

class C { var x: i32; }

impl array(C, 2) as Core.DestroyImpl {
  fn Op(ref unused self) { Core.Print(100); }
}

class Holder { var a: array(C, 2); }

fn Make() -> Holder { return {.a = ({.x = 1}, {.x = 2})}; }

inline Cpp '''c++
#include <type_traits>
inline void MakeAndDestroy() { Carbon::Holder holder = Carbon::Make(); }
inline int Triviality() {
  return std::is_trivially_destructible_v<Carbon::Holder> ? 7 : 8;
}
''';

fn InCarbon() { var unused holder: Holder = {.a = ({.x = 1}, {.x = 2})}; }

fn Run() {
  InCarbon();
  Core.Print(1);
  Cpp.MakeAndDestroy();
  Core.Print(Cpp.Triviality());
}
