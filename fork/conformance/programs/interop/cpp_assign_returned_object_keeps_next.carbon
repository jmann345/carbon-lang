// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// KNOWN-FAIL: OUTPUT-MISMATCH an assignment to an object with a non-trivial move gives a C++ function the address of the object, and the function overwrites a member that C++ placed in its tail padding
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   42
//   42
//
// C++ places `next` in the tail padding of its Carbon base class, and the
// function that returns the base class writes all of its bytes. An assignment has
// to leave `next` as it is, as it does for classes that copying their bytes moves
// (`cpp_member_in_padding_of_carbon_class`). `Own` has the padding itself, and
// `Outer` has it from a C++ class.

import Core library "io";
import Cpp inline '''c++
#include <string>
struct Padded { std::string s; int n; };
''';
base class Own { var s: Cpp.std.string; var n: i32; }
base class Outer { extend base: Cpp.Padded; }
inline Cpp '''c++
template <typename T> struct Derived : T { signed char next = 42; };
inline Derived<Carbon::Own> own;
inline Derived<Carbon::Outer> outer;
inline Carbon::Own* _Nonnull OwnBase() { return &own; }
inline Carbon::Outer* _Nonnull OuterBase() { return &outer; }
inline Carbon::Own MakeOwn() { return Carbon::Own(); }
inline Carbon::Outer MakeOuter() { return Carbon::Outer(); }
inline int OwnNext() { return own.next; }
inline int OuterNext() { return outer.next; }
''';
fn Run() -> i32 {
  *Cpp.OwnBase() = Cpp.MakeOwn();
  Core.Print(Cpp.OwnNext());
  *Cpp.OuterBase() = Cpp.MakeOuter();
  Core.Print(Cpp.OuterNext());
  return 0;
}
