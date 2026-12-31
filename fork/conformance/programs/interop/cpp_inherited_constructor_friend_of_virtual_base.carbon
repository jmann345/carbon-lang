// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: COMPILE-FAIL the friends of a base class are only known once something has completed the class
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   14
//
// C++ checks a constructor that a class inherits as a member of the base class.
// So a friend of a virtual base class can use a private one.

import Core library "io";
import Cpp;

class Friend;

inline Cpp '''c++
class Base {
  friend class Carbon::Friend;
  Base(int v) : v(v) {}

 public:
  int v;
};
class Derived : public virtual Base {
 public:
  using Base::Base;
  Derived() = delete;
  int extra = 4;
  int Get() const { return v * 10 + extra; }
};
''';

class Friend {
  fn Make() -> i32 {
    let derived: Cpp.Derived = 1;
    return derived.Get();
  }
}

fn Run() { Core.Print(Friend.Make()); }
