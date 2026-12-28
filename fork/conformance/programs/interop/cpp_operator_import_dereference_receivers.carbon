// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — synthesizing Carbon overloads for imported C++ types
// EXPECT-EXIT: 42
//
// Both spellings use operator*. The four overloads expose different cells,
// and a write through the mutable reference must reach the original cell.

import Cpp inline '''c++
struct Cell { int value; };
struct Cursor {
  Cell a{1}, b{4}, c{5}, d{6};
  Cell& operator*() & { return a; }
  const Cell& operator*() const& { return b; }
  const Cell& operator*() const&& { return c; }
  Cell& operator*() && { return d; }
  Cell* operator->() = delete;
};
inline Cursor Make() { return {}; }
''';

fn Read(x: Cpp.Cursor) -> i32 { return x->value; }

fn ReadConst(p: const Cpp.Cursor*) -> i32 { return (*p)->value; }

fn Run() -> i32 {
  var x: Cpp.Cursor = Cpp.Make();
  x->value = 27;
  return (*x).value + ReadConst(&x) + Read(x) + Cpp.Make()->value;
}
