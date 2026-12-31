// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — importing/calling C++ functions and methods
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
//   6
//   7
//   8
//   54
//
// A conversion to a C++ class can call a constructor that the class inherits
// from its base. As in C++, this makes an object of the class, and so also sets
// the fields that the base doesn't have.

import Core library "io";
import Cpp inline '''c++
struct Id {
  int value;
  Id(int value) : value(value) {}
};
struct UserId : Id { using Id::Id; };
struct Account : Id { using Id::Id; int extra = 4; };
inline int Take(const UserId& id) { return id.value; }
inline int TakeAccount(Account a) { return a.value * 10 + a.extra; }
''';

fn Make() -> Cpp.UserId { return 7; }

fn Run() -> i32 {
  Core.Print(Cpp.Take(5));
  let a: Cpp.UserId = 6;
  Core.Print(a.value);
  Core.Print(Make().value);
  Core.Print((8 as Cpp.UserId).value);
  Core.Print(Cpp.TakeAccount(5));
  return 0;
}
