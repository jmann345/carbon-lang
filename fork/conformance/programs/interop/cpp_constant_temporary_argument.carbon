// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — importing/calling C++ functions and methods
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   6
//   0
//   0
//   5
//   6
//   6
//   -6
//   5
//   6
//
// A constant that is passed to a C++ parameter through a temporary: for a
// parameter such as `short`, `const short&` or `const double&`, the thunk of the
// C++ function takes the address of an object that the Carbon function makes.
// Two such arguments are two objects, so C++ sees two addresses, also if the
// constants are equal. A value of class type is not passed like that, so C++ can
// see one address for two of them (docs/design/values.md, "Interop with C++
// `const &` and `const` methods"). A method can write to the result of a
// `constexpr` function, and C++ can write to a Carbon object through a pointer
// to a temporary.

import Core library "io";

import Cpp inline '''c++
inline short Next(short s) {
  s += 1;
  return s;
}
inline bool AreSame(const short& a, const short& b) { return &a == &b; }
inline bool AreSame(const double& a, const double& b) { return &a == &b; }
constexpr short Half(short x) { return x / 2; }
inline int Increment(int* _Nonnull p) { return ++*p; }
''';

interface Bump {
  fn Op(ref self) -> i32;
}

impl i16 as Bump {
  fn Op(ref self) -> i32 {
    self += 1;
    return self as i32;
  }
}

class Counter {
  var n: i32;
  fn Address(ref self) -> i32* { return &self.n; }
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-self.n); }
  }
}

fn Run() {
  Core.Print(Cpp.Next(5) as i32);
  Core.Print(if Cpp.AreSame(5 as i16, 5 as i16) then 1 else 0);
  Core.Print(if Cpp.AreSame(5.0 as f64, 5.0 as f64) then 1 else 0);
  Core.Print(Cpp.Half(10) as i32);
  Core.Print(Cpp.Half(10).(Bump.Op)());
  Core.Print(Cpp.Increment(({.n = 5} as Counter).Address()));
  for (i: i32 in Core.Range(2)) {
    Core.Print(Cpp.Half(10).(Bump.Op)() - 1 + i);
  }
}
