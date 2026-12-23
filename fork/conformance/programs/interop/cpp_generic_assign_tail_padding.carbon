// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: OUTPUT-MISMATCH an assignment in a checked generic copies a C++ object that copying its bytes doesn't move over the tail padding, where C++ placed a member of a derived class
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   42
//   42
//   42
//
// C++ places `Derived::next` in the tail padding of `Guard`. An assignment to
// the `Guard` part leaves it alone: in C++, in Carbon, and in a checked generic.

import Core library "io";
import Cpp inline '''c++
struct Guard {
  int n;
  signed char m = 1;
  explicit Guard(int n) : n(n) {}
  ~Guard() {}
};
struct Derived : Guard {
  signed char next = 42;
  Derived() : Guard(0) {}
};
inline Guard* Base(Derived* p) { return p; }
inline void CppSet(Guard* p, const Guard& v) { *p = v; }
''';

fn Set[T: Core.Copy](p: T*, value: T) { *p = value; }

fn Run() -> i32 {
  var derived: Cpp.Derived = Cpp.Derived.Derived();
  Cpp.CppSet(Cpp.Base(&derived), Cpp.Guard.Guard(4));
  Core.Print(derived.next as i32);
  *Cpp.Base(&derived).Get() = Cpp.Guard.Guard(5);
  Core.Print(derived.next as i32);
  Set(Cpp.Base(&derived).Get(), Cpp.Guard.Guard(6));
  Core.Print(derived.next as i32);
  return 0;
}
