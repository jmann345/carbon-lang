// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
//   5
//   6
//   5
//   5
//   7
//   8
//   5
//   9
//
// A virtual base reached through a private path and a public path, inside a
// class derived further. Conversions start from the most derived pointer, from
// a middle pointer inside it, from a value, and from a temporary.

import Core library "io";
import Cpp;

inline Cpp '''
struct V { int v; };
struct L : virtual V { int l; };
struct R : virtual V { int r; };
struct D : private L, public R { int d; };
struct E : D { int e; };

inline auto TheE() -> E* _Nonnull {
  static E e;
  e.v = 5;
  e.r = 6;
  e.d = 7;
  e.e = 8;
  return &e;
}

inline auto MakeE(int v) -> E {
  E e;
  e.v = v;
  return e;
}
''';

fn ReadValue(e: Cpp.E) -> i32 {
  return e.v;
}

fn Run() -> i32 {
  let e: Cpp.E* = Cpp.TheE();
  let ev: Cpp.V* = e;
  Core.Print(ev->v);
  let d: Cpp.D* = e;
  let dv: Cpp.V* = d;
  Core.Print(dv->v);
  let r: Cpp.R* = e;
  Core.Print(r->r);
  let rv: Cpp.V* = r;
  Core.Print(rv->v);
  Core.Print(e->v);
  Core.Print(e->d);
  Core.Print(e->e);
  Core.Print(ReadValue(*e));
  Core.Print(Cpp.MakeE(9).v);
  return 0;
}
