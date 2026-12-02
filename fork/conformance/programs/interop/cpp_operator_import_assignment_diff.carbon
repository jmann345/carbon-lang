// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — synthesizing Carbon overloads for imported C++ types
// EXPECT-EXIT: 0
//
// Differential test for C++ assignment and mutating operator import, both
// directly and through Carbon checked generics (`Core.AssignWith`,
// `Core.Assign`, `Core.AddAssignWith`, `Core.Inc`). Verifies:
// - `operator=(int)`, `operator=(const Cell&)`, `operator=(Cell&&)` selection
//   (distinguished via separate side-effect counters),
// - `&`-ref-qualified `operator=(int) &` directly and in checked generics,
// - in-place `ref self` mutation through checked generics for `=`, `+=`, `++`.

import Core library "io";
import Cpp inline '''c++
struct Cell {
  int value;
  int int_assigns;
  int copy_assigns;
  int move_assigns;
  int add_assigns;
  int incs;

  explicit Cell(int v)
      : value(v),
        int_assigns(0),
        copy_assigns(0),
        move_assigns(0),
        add_assigns(0),
        incs(0) {}
  Cell(const Cell&) = default;
  Cell(Cell&&) = default;

  static auto Make(int v) -> Cell { return Cell(v); }

  auto operator=(int n) -> Cell& {
    value = n;
    int_assigns = int_assigns + 1;
    return *this;
  }

  auto operator=(const Cell& other) -> Cell& {
    value = other.value;
    copy_assigns = copy_assigns + 1;
    return *this;
  }

  auto operator=(Cell&& other) -> Cell& {
    value = other.value + 1000;
    move_assigns = move_assigns + 1;
    return *this;
  }

  auto operator+=(int n) -> Cell& {
    value = value + n;
    add_assigns = add_assigns + 1;
    return *this;
  }

  auto operator++() -> Cell& {
    value = value + 1;
    incs = incs + 1;
    return *this;
  }
};

struct RefQual {
  int value;
  int assigns;

  explicit RefQual(int v) : value(v), assigns(0) {}
  RefQual(const RefQual&) = default;
  RefQual(RefQual&&) = default;

  static auto Make(int v) -> RefQual { return RefQual(v); }

  auto operator=(int n) & -> RefQual& {
    value = n * 3 + 1;
    assigns = assigns + 1;
    return *this;
  }
};
''';

fn NextStep(ref state: i32) -> i32 {
  state = (state * 73 + 19) % 251;
  return state;
}

fn AssignWithGeneric[U: type, T: Core.AssignWith(U)](ref dst: T, src: U) {
  dst = src;
}

fn AssignSame[T: Core.Assign](ref dst: T, src: T) {
  dst = src;
}

fn AddAssignGeneric[U: type, T: Core.AddAssignWith(U)](ref dst: T, src: U) {
  dst += src;
}

fn IncGeneric[T: Core.Inc](ref dst: T) {
  ++dst;
}

fn Run() -> i32 {
  var seed: i32 = 17;
  var c1: Cpp.Cell = Cpp.Cell.Make(NextStep(ref seed));
  var c2: Cpp.Cell = Cpp.Cell.Make(NextStep(ref seed));
  var rq: Cpp.RefQual = Cpp.RefQual.Make(NextStep(ref seed));

  var i: i32 = 0;
  while (i < 4) {
    let a: i32 = NextStep(ref seed);
    let b: i32 = NextStep(ref seed);

    // Direct `operator=(int)` and `&`-ref-qualified `operator=(int) &`.
    c1 = a;
    rq = a;
    Core.Print(c1.value);
    Core.Print(rq.value);

    // Direct copy assignment from `var` lvalue and `let` immutable value.
    c2 = c1;
    let snap: Cpp.Cell = Cpp.Cell.Make(b);
    c1 = snap;
    Core.Print(c2.value);
    Core.Print(c1.value);

    // Direct move assignment from initializing temporary.
    c1 = Cpp.Cell.Make(a + b);
    Core.Print(c1.value);

    // Checked generics mutating `ref dst` in place.
    AssignWithGeneric(ref c1, b);
    AssignWithGeneric(ref rq, b);
    AssignSame(ref c2, c1);
    AddAssignGeneric(ref c2, a);
    IncGeneric(ref c2);
    Core.Print(c1.value);
    Core.Print(c2.value);
    Core.Print(rq.value);

    i = i + 1;
  }

  Core.Print(c1.int_assigns);
  Core.Print(c1.copy_assigns);
  Core.Print(c1.move_assigns);
  Core.Print(c2.copy_assigns);
  Core.Print(c2.add_assigns);
  Core.Print(c2.incs);
  Core.Print(rq.assigns);
  return 0;
}
