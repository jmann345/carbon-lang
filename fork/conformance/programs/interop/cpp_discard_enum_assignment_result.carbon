// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — synthesizing Carbon overloads for imported C++ types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   -11
//   11
//   -12
//   20
//   23
//   -13
//   30
//   36
//   -14
//   14
//   -15
//   20
//   29
//
// Both operators return a fresh enum. The const int& parameter of Cell
// needs a C++ thunk. Plain takes an int directly. The checked generic
// sees a resultless AssignWith.Op in both cases. The hidden enum must
// be destroyed once, before 20, even when no ABI thunk is needed.
// The positive sums also check that each assignment ran just once.

import Core library "io";
import Cpp inline '''c++
enum class Tag : int { A = 11, B = 12, C = 13, D = 14, E = 15 };
struct Cell {
  int sum;
  static auto Make() -> Cell { return Cell{0}; }
  auto operator=(const int& n) noexcept -> Tag {
    sum += n;
    return static_cast<Tag>(n);
  }
};
struct Plain {
  int sum;
  static auto Make() -> Plain { return Plain{0}; }
  auto operator=(int n) noexcept -> Tag {
    sum += n;
    return static_cast<Tag>(n);
  }
};
''';

impl Cpp.Tag as Core.DestroyImpl {
  fn Op(ref self) { Core.Print(-(self as i32)); }
}

fn Checked[T: Core.AssignWith(i32)](ref dst: T, n: i32) {
  dst = n;
  Core.Print(20);
}

fn Deferred[template T: type](ref dst: T, n: i32) {
  dst = n;
  Core.Print(30);
}

fn Run() {
  var cell: Cpp.Cell = Cpp.Cell.Make();
  let first: i32 = 11;
  cell = first;
  Core.Print(cell.sum);
  Checked(ref cell, 12);
  Core.Print(cell.sum);
  Deferred(ref cell, 13);
  Core.Print(cell.sum);

  var plain: Cpp.Plain = Cpp.Plain.Make();
  let next: i32 = 14;
  plain = next;
  Core.Print(plain.sum);
  Checked(ref plain, 15);
  Core.Print(plain.sum);
}
