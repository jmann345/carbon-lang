// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   3
//   4
//   1
//   1
//   1
//
// A C++ diamond whose shared base is virtual. Carbon converts the most derived
// pointer to each base, and converts a pointer to each middle base on to the
// virtual base. The middle bases are reached inside the full object, where the
// virtual base sits at an offset that only the object's vtable gives.

import Core library "io";
import Cpp;

inline Cpp '''
struct V { int v; };
struct L : virtual V { int l; };
struct R : virtual V { int r; };
struct D : L, R { int d; };

inline auto NewDiamond() -> D* _Nonnull {
  D* d = new D;
  d->v = 1;
  d->l = 2;
  d->r = 3;
  d->d = 4;
  return d;
}
''';

fn Run() -> i32 {
  let d: Cpp.D* = Cpp.NewDiamond();
  let pv: Cpp.V* = d;
  let pl: Cpp.L* = d;
  let pr: Cpp.R* = d;
  Core.Print(pv->v);
  Core.Print(pl->l);
  Core.Print(pr->r);
  Core.Print(d->d);
  let lv: Cpp.V* = pl;
  let rv: Cpp.V* = pr;
  Core.Print(lv->v);
  Core.Print(rv->v);
  Core.Print(d->v);
  return 0;
}
