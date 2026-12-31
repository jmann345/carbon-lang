// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: COMPILE-FAIL only friends of the class itself and of the class that declares the constructor can use it
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   34
//
// A protected constructor of `Base` can be used where a class between the two
// has access: `Mid` derives from `Base`, and each `Derived` is a `Mid`.

import Core library "io";
import Cpp;

class Friend;

inline Cpp '''c++
class Base {
 public:
  int v;

 protected:
  Base(int v) : v(v) {}
};
class Mid : public Base {
  friend class Carbon::Friend;

 public:
  using Base::Base;
};
class Derived : public Mid {
 public:
  using Mid::Mid;
  int extra = 4;
  int Get() const { return v * 10 + extra; }
};
''';

class Friend {
  fn Make() -> i32 {
    let derived: Cpp.Derived = 3;
    return derived.Get();
  }
}

fn Run() { Core.Print(Friend.Make()); }
