// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — synthesizing Carbon overloads for imported C++ types
// EXPECT-EXIT: 42
//
// The initializer of p keeps its temporary owner alive through the read.
// Only argument-dependent lookup can find the hidden friend.

import Cpp inline '''c++
inline int drops;
struct Cell { int value; };
struct Owner {
  Cell cell{41};
  Owner() = default;
  Owner(const Owner&) = delete;
  ~Owner() { ++drops; }
  friend const Cell& operator*(const Owner& p) { return p.cell; }
};
inline Owner Make() { return Owner(); }
inline int Drops() { return drops; }
''';

fn Read() -> i32 {
  let p: const Cpp.Cell* = &(*Cpp.Make());
  if (Cpp.Drops() != 0) { return 0; }
  return p->value;
}

fn Run() -> i32 {
  let value: i32 = Read();
  return value + Cpp.Drops();
}
