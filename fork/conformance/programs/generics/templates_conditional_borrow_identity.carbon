// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Integrated templates
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   1
//   2
//   1
//   -2
//   -1
//
// Check the observer on two direct bindings first. It compares addresses
// so a copy with the same field value would print 0. Observe all three
// selections after the last call to catch reuse of a single result slot.

import Core library "io";
import Cpp;

class Ticket {
  var id: i32;
  fn Borrow(self) -> val Self { return self; }
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}

inline Cpp '''c++
inline int Which(const Carbon::Ticket& t, int* _Nonnull a, int* _Nonnull b) {
  if (&t.id == a) return 1;
  if (&t.id == b) return 2;
  return 0;
}
''';

fn Pick[template T: type](first: bool, x: T, y: T) -> val T {
  let selected: T = if first then x.Borrow() else y.Borrow();
  return selected;
}

fn Run() {
  var a: Ticket = {.id = 1};
  var b: Ticket = {.id = 2};
  let x: Ticket = a;
  let y: Ticket = b;
  Core.Print(Cpp.Which(x, &a.id, &b.id));
  Core.Print(Cpp.Which(y, &a.id, &b.id));

  let left: Ticket = Pick(true, a, b);
  let right: Ticket = Pick(false, a, b);
  let again: Ticket = Pick(true, a, b);
  Core.Print(Cpp.Which(left, &a.id, &b.id));
  Core.Print(Cpp.Which(right, &a.id, &b.id));
  Core.Print(Cpp.Which(again, &a.id, &b.id));
}
