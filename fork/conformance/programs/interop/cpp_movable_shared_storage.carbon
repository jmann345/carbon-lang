// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   16909060
//   5
//   42
//
// A checked generic moves a value into an object that shares its storage with a
// live field: x has the address of the empty member tag, and next is in the tail
// padding of Padded. The move leaves both alone.

import Core library "io";
import Cpp inline '''c++
struct Tag {};
struct Holder {
  [[no_unique_address]] Tag tag;
  int x;
  Holder() : x(0x01020304) {}
};
inline Holder MakeHolder() { return Holder(); }
struct Padded { int n; signed char m = 1; };
struct Derived : Padded { signed char next = 42; Derived() { n = 0; } };
inline Padded* _Nonnull Base(Derived* _Nonnull p) { return p; }
inline Derived MakeDerived() { return Derived(); }
inline Padded MakePadded(int n) { Padded p; p.n = n; return p; }
''';

fn Set[T: Core.Copy & Core.Movable](p: T*, v: T) { *p = v; }

fn Run() {
  var h: Cpp.Holder = Cpp.MakeHolder();
  Set(&h.tag, {} as Cpp.Tag);
  Core.Print(h.x);
  var d: Cpp.Derived = Cpp.MakeDerived();
  Set(Cpp.Base(&d), Cpp.MakePadded(5));
  Core.Print(d.n);
  Core.Print(d.next as i32);
}
