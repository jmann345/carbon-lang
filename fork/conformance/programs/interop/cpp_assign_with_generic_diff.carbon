// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — synthesizing Carbon overloads for imported C++ types
// EXPECT-EXIT: 0
//
// Differential test for `Core.AssignWith` on an imported C++ class. Checked
// generics constrained by `Core.Assign` and `Core.AssignWith(U)` assign a C++
// class through the `operator=` that C++ overload resolution selects for a
// non-const lvalue and a value: copy assignment, also for a temporary
// argument, and a converting operator for `i32`. The operators count their
// calls on the C++ side. The same generic assigns a Carbon class through its
// own impl.

import Core library "io";
import Cpp inline '''c++
struct Tally {
  int copies = 0;
  int moves = 0;
  int ints = 0;
};
inline Tally tally;

struct Counted {
  int value;

  explicit Counted(int v) : value(v) {}
  Counted(const Counted&) = default;
  Counted(Counted&&) = default;

  auto operator=(const Counted& other) -> Counted& {
    value = other.value;
    ++tally.copies;
    return *this;
  }
  auto operator=(Counted&& other) -> Counted& {
    value = other.value;
    ++tally.moves;
    return *this;
  }
  auto operator=(int n) -> Counted& {
    value = n;
    ++tally.ints;
    return *this;
  }

  static auto Make(int v) -> Counted { return Counted(v); }
};

inline auto Copies() -> int { return tally.copies; }
inline auto Moves() -> int { return tally.moves; }
inline auto Ints() -> int { return tally.ints; }
''';

class CarbonBox {
  var v: i32;
  var assigns: i32;

  fn Make(x: i32) -> Self {
    return {.v = x, .assigns = 0};
  }

  impl as Core.AssignWith(Self) {
    fn Op(ref self, other: Self) {
      self.v = other.v;
      self.assigns = self.assigns + 1;
    }
  }
}

fn AssignSame[T: Core.Assign](ref dst: T, src: T) {
  dst = src;
}

fn AssignFrom[U: type, T: Core.AssignWith(U)](ref dst: T, src: U) {
  dst = src;
}

fn Run() -> i32 {
  var a: Cpp.Counted = Cpp.Counted.Make(1);
  var b: Cpp.Counted = Cpp.Counted.Make(2);

  AssignSame(ref a, b);
  Core.Print(a.value);

  AssignSame(ref a, Cpp.Counted.Make(7));
  Core.Print(a.value);

  let n: i32 = 42;
  AssignFrom(ref a, n);
  Core.Print(a.value);

  var c1: CarbonBox = CarbonBox.Make(3);
  var c2: CarbonBox = CarbonBox.Make(9);
  AssignSame(ref c1, c2);
  Core.Print(c1.v);

  Core.Print(Cpp.Copies());
  Core.Print(Cpp.Moves());
  Core.Print(Cpp.Ints());
  Core.Print(c1.assigns);
  return 0;
}
