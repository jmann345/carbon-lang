// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — importing/calling C++ functions and methods
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   54
//   1
//   0
//
// A template constraint can ask for a function that makes an object of the
// class. A constructor that a C++ class inherits is one, unless it is deleted
// for the class. The class has no other constructor here than its copy
// constructor, because a constraint only looks at a single C++ function.

import Core library "io";
import Cpp inline '''c++
struct Id {
  int value;
  Id(int value) : value(value) {}
};
struct Account : Id {
  using Id::Id;
  Account(const Account&) = default;
  int extra = 4;
};
struct Closed {
  struct Account : Id {
    using Id::Id;
    Account(const Account&) = default;
    Id extra;
  };
};
''';

template constraint HasAccount {
  fn Account(value: i32) -> Self;
}

fn Make(template T: HasAccount, value: i32) -> T { return T.Account(value); }

overload fn Rank[template T: HasAccount](unused p: T*) -> i32 { return 1; }
overload fn Rank[template T: type](unused p: T*) -> i32 { return 0; }

fn RankAll(open: Cpp.Account*, closed: Cpp.Closed.Account*) {
  Core.Print(Rank(open));
  Core.Print(Rank(closed));
}

fn Run() -> i32 {
  var a: Cpp.Account = Make(Cpp.Account, 5);
  Core.Print(a.value * 10 + a.extra);
  RankAll(&a, &a unsafe as Cpp.Closed.Account*);
  return 0;
}
