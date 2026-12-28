// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Error handling: C++ exception interop (-fno-except config, calling throwing C++, exporting Carbon errors as std::expected/exceptions)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
//   6
//   1
//   0
//   -1
//   6
//   1
//
// A pointer that is not null points to the object of C++: Carbon writes through
// it and C++ sees the write. The object stays alive, because the result owns
// only the pointer. When the call throws there is no pointer, and the object is
// unchanged.

import Core library "io";
import Cpp inline '''c++
struct Cell {
  static inline int alive = 0;
  int value = 5;
  Cell() { ++alive; }
  Cell(const Cell&) = delete;
  ~Cell() { --alive; }
};
inline Cell cell;
inline Cell* _Nonnull Find(int n) { if (n < 0) throw 1; return &cell; }
inline const void* _Nonnull Address(int n) { if (n < 0) throw 1; return &cell; }
inline bool IsCell(const void* _Nonnull p) { return p == &cell; }
''';

fn Change(n: i32) -> Core.Result((), Cpp.Exception) {
  let p: Cpp.Cell* = Cpp.Find(n)?;
  Core.Print(p->value);
  p->value = 6;
  Core.Print(Cpp.cell.value);
  if (Cpp.IsCell(Cpp.Address(n)?)) { Core.Print(1); }
  return Core.Result((), Cpp.Exception).Success(());
}
fn Report(n: i32) {
  match (Change(n)) {
    case .Success(unused v: ()) => { Core.Print(0); }
    case .Failure(unused e: Cpp.Exception) => { Core.Print(-1); }
  }
}
fn Run() -> i32 {
  Report(1);
  Report(-1);
  Core.Print(Cpp.cell.value);
  Core.Print(Cpp.Cell.alive);
  return 0;
}
