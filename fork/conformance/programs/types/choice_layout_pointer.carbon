// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   -7
//   8
//   -8
//
// The specialization names a C++ class which cannot move by bytes. Its
// storage contains only a pointer. Replacing the enclosing object still
// has to destroy its old value before the next statement.

import Core library "io";
import Cpp inline '''c++
struct Owner {
  explicit Owner(int n) : n(n) {}
  Owner(const Owner&) = delete;
  Owner(Owner&&) = delete;
  ~Owner() {}
  int n;
};
''';

choice Link(T: type) { Address(p: T*), Empty }
alias Key = Link(Cpp.Owner);

class Entry {
  var n: i32;
  var link: Key;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-self.n); }
  }
}

fn Run() {
  var owner: Cpp.Owner = Cpp.Owner.Owner(7);
  var x: Entry = {.n = owner.n, .link = Key.Address(&owner)};
  Core.Print(x.n);
  x = {.n = 8, .link = Key.Empty};
  Core.Print(x.n);
}
