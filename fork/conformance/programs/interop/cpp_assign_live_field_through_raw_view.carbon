// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — synthesizing Carbon overloads for imported C++ types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   12
//   23
//   34
//   8
//
// The complete packet already occupies this slot. A cast on the way to its
// field does not make the assignment target raw storage. The three right
// operands select copy, move and converting assignment respectively.

import Core library "io";
import Cpp inline '''c++
struct Cell {
  int n;
  explicit Cell(int n) : n(n) {}
  Cell(const Cell&) = default;
  Cell(Cell&&) = default;
  Cell& operator=(const Cell& src) {
    n = 10 + src.n;
    return *this;
  }
  Cell& operator=(Cell&& src) {
    n = 20 + src.n;
    return *this;
  }
  Cell& operator=(int src) {
    n = 30 + src;
    return *this;
  }
  static Cell Make(int n) { return Cell(n); }
};
''';

class Packet {
  var guard: i32;
  var cell: Cpp.Cell;
}

fn PutTemporary[template T: Core.Destroy](ref raw: Core.MaybeUnformed(T)) {
  (raw unsafe as T).cell = Cpp.Cell.Make(3);
}

fn PutInt[T: Core.AssignWith(i32)](ref dst: T, value: i32) {
  dst = value;
}

fn Run() -> i32 {
  var raw: Core.MaybeUnformed(Packet);
  raw unsafe as Packet = {.guard = 8, .cell = Cpp.Cell.Make(1)};
  var source: Cpp.Cell = Cpp.Cell.Make(2);
  (raw unsafe as Packet).cell = source;
  Core.Print((raw unsafe as Packet).cell.n);
  PutTemporary(ref raw);
  Core.Print((raw unsafe as Packet).cell.n);
  PutInt(ref (raw unsafe as Packet).cell, 4);
  Core.Print((raw unsafe as Packet).cell.n);
  Core.Print((raw unsafe as Packet).guard);
  Core.SelfDestruct(ref (raw unsafe as Packet));
  return 0;
}
