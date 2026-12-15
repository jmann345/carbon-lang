// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — synthesizing Carbon overloads for imported C++ types
// EXPECT-EXIT: 0
//
// Differential test for an assignment whose operands have template-dependent
// types. It is decided when the template is instantiated, as the same
// statement is in concrete code: a C++ class calls the `operator=` that C++
// selects (copy assignment for a value, move assignment for a temporary made
// in the template, a converting operator for `i32`), a
// Carbon class calls its `Core.AssignWith` impl, and a Carbon class with no
// impl is assigned directly. The operators count their calls.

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

class Plain {
  var v: i32;
}

fn AssignTemplate[template T: type](ref dst: T, src: T) {
  dst = src;
}

fn AssignFromTemplate[template U: type, template T: type](ref dst: T, src: U) {
  dst = src;
}

fn AssignMade[template T: type](ref dst: T) {
  dst = T.Make(8);
}

fn Run() -> i32 {
  var a: Cpp.Counted = Cpp.Counted.Make(1);
  var b: Cpp.Counted = Cpp.Counted.Make(2);

  AssignTemplate(ref a, b);
  Core.Print(a.value);

  AssignTemplate(ref a, Cpp.Counted.Make(7));
  Core.Print(a.value);

  let n: i32 = 42;
  AssignFromTemplate(ref a, n);
  Core.Print(a.value);

  AssignMade(ref a);
  Core.Print(a.value);

  var c1: CarbonBox = CarbonBox.Make(3);
  var c2: CarbonBox = CarbonBox.Make(9);
  AssignTemplate(ref c1, c2);
  Core.Print(c1.v);

  var p1: Plain = {.v = 4};
  var p2: Plain = {.v = 5};
  AssignTemplate(ref p1, p2);
  Core.Print(p1.v);

  Core.Print(Cpp.Copies());
  Core.Print(Cpp.Moves());
  Core.Print(Cpp.Ints());
  Core.Print(c1.assigns);
  return 0;
}
