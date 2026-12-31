// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   0
//   0
//   0
//   1
//   1
//   0
//   1
//   1
//   0

// The bytes of a C++ class move its value if it is trivially copyable. A class
// that can point into itself doesn't qualify, also if it is `trivial_abi`. Its
// constructor can move it as a part of another object, but not yet if C++ passes
// it in registers: a `choice` could hold that object, and moves only bytes.

import Core library "io";
import Cpp inline '''c++
struct Point { int x; int y; };
struct Pinned {
  int n;
  int* self;
  explicit Pinned(int n) : n(n), self(&this->n) {}
  Pinned(const Pinned& other) : n(other.n), self(&this->n) {}
  ~Pinned() {}
};
struct [[clang::trivial_abi]] InRegisters {
  int n;
  int* self;
  explicit InRegisters(int n) : n(n), self(&this->n) {}
  InRegisters(const InRegisters& other) : n(other.n), self(&this->n) {}
  ~InRegisters() {}
};
struct Dynamic { virtual int Id() const { return 1; } };
''';

class Holder { var p: Cpp.Pinned; }
class Slot(T: Core.Destroy) { var full: bool; var v: Core.MaybeUnformed(T); }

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
  Print(Cpp.Point);
  Print(Cpp.Pinned);
  Print(Cpp.InRegisters);
  Print(Cpp.Dynamic);
  Print(Holder);
  Print(Slot(Cpp.Point));
  Print(Slot(Cpp.Pinned));
  Print(array(Cpp.Pinned, 0));
  Print(array(Cpp.Pinned, 2));
  Print((Cpp.Point, Cpp.InRegisters));
}
