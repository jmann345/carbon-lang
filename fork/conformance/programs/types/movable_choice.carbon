// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   1
//   1
//   0
//   1

// A `choice` can be transferred if each alternative can.

import Core library "io";
import Cpp inline '''c++
struct Pinned {
  int n;
  int* self;
  explicit Pinned(int n) : n(n), self(&this->n) {}
  Pinned(const Pinned& other) : n(other.n), self(&this->n) {}
  ~Pinned() {}
};
''';

choice Tag { A, B }
choice Payload { None, One(x: i32), Two(x: i32, y: (i8, i64)) }

interface Answer { fn Get() -> i32; }
class Ask(T: type) {}
match_first {
  impl forall [T: Core.Movable] Ask(T) as Answer {
    fn Get() -> i32 { return 1; }
  }
  impl forall [T: type] Ask(T) as Answer {
    fn Get() -> i32 { return 0; }
  }
}

fn Print(generic T: type) { Core.Print((Ask(T) as Answer).Get()); }

fn Run() {
  Print(Tag);
  Print(Payload);
  Print(Core.Optional(i32));
  Print(Core.Optional(Cpp.Pinned));
  Print(Core.Optional(Cpp.Pinned*));
}
