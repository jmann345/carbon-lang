// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
//   8
//   16
//   8
//   2
//
// This file uses a C++ class of the library before it declares it. It is the same
// class afterwards.

import Core library "io";
import Cpp;
import library "account";

fn Before() -> i32 { return Balance(Open()); }

inline Cpp '''
struct Account { int balance; };
inline int Twice(const Account& a) { return a.balance * 2; }
''';

fn Run() -> i32 {
  Core.Print(Before());
  Deposit(Open(), 3);
  Core.Print(Open()->balance);
  Core.Print(Cpp.Twice(*Open()));
  let mine: Cpp.Account* = Open();
  Core.Print(Balance(mine));
  Core.Print(Cpp.Account.(Label.Get)());
  return 0;
}
