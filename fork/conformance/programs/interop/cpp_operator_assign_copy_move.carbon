// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — synthesizing Carbon overloads for imported C++ types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//   7
//   42
//   1
//   1
//   1
//
// An assignment to a C++ class calls the `operator=` that C++ overload
// resolution selects: copy assignment for a variable, move assignment for a
// temporary, and a converting operator for another type. The operators count
// their calls on the C++ side, and the counts are read back at the end.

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

import Core library "io";

fn Run() -> i32 {
  var a: Cpp.Counted = Cpp.Counted.Make(1);
  var b: Cpp.Counted = Cpp.Counted.Make(2);

  // A variable on the right: copy assignment.
  a = b;
  Core.Print(a.value);

  // A temporary on the right: move assignment.
  a = Cpp.Counted.Make(7);
  Core.Print(a.value);

  // Another type on the right: the converting operator.
  a = 42;
  Core.Print(a.value);

  Core.Print(Cpp.Copies());
  Core.Print(Cpp.Moves());
  Core.Print(Cpp.Ints());
  return 0;
}
