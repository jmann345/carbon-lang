// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: COMPILE-FAIL name lookup finds no constructor that is public, and does not ask about a friend of the base class
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   24
//
// A friend of the base class can call a protected constructor that a class
// inherits, also if the class has no public constructor.

import Core library "io";
import Cpp;

class Friend;

inline Cpp '''c++
class Base {
  friend class Carbon::Friend;

 public:
  int v;

 protected:
  Base(int v) : v(v) {}
};
class Derived : public Base {
 public:
  using Base::Base;
  Derived(const Derived&) = default;
  int extra = 4;
  int Get() const { return v * 10 + extra; }
};
''';

class Friend {
  fn Make() -> i32 {
    let derived: Cpp.Derived = Cpp.Derived.Derived(2);
    return derived.Get();
  }
}

fn Run() { Core.Print(Friend.Make()); }
