// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   41
//   42
//   43
//   44
//
// One checked specific receives a base address, a complete array element
// and an adjusted virtual-base address. A second specific copies an empty
// base. The C++ getters keep every enclosing type private to C++.

import Core library "io";
import Cpp inline '''c++
struct Part {
  int n;
  signed char m;
  explicit Part(int v) : n(v), m(v + 1) {}
  ~Part() {}
};
struct Row : Part {
  signed char tag;
  explicit Row(int v, int t) : Part(v), tag(t) {}
};
struct VirtualRow : virtual Part {
  int tag = 43;
  VirtualRow() : Part(3) {}
};
struct Empty { ~Empty() {} };
struct Bits : Empty { int tag; };

static Row source(7, 61), target(1, 41);
static Part array[] = {Part(2), Part(42)};
static VirtualRow other;
static Bits bits1{{}, 62}, bits2{{}, 44};

inline Part* Source() { return &source; }
inline Part* Base() { return &target; }
inline Part* Element() { return &array[0]; }
inline Part* Virtual() { return &other; }
inline Empty* EmptySource() { return &bits1; }
inline Empty* EmptyTarget() { return &bits2; }
inline bool Updated(const Part& p) { return p.n == 7 && p.m == 8; }
inline int ReadBase() {
  return Updated(target) && source.tag == 61 ? target.tag : -1;
}
inline int ReadElement() { return Updated(array[0]) ? array[1].n : -1; }
inline int ReadVirtual() { return Updated(other) ? other.tag : -1; }
inline int ReadEmpty() { return bits1.tag == 62 ? bits2.tag : -1; }
''';

fn Set[T: Core.Copy](dst: T*, src: T*) { *dst = *src; }

fn Run() -> i32 {
  Set(Cpp.Base().Get(), Cpp.Source().Get());
  Set(Cpp.Element().Get(), Cpp.Source().Get());
  Set(Cpp.Virtual().Get(), Cpp.Source().Get());
  Set(Cpp.EmptyTarget().Get(), Cpp.EmptySource().Get());
  Core.Print(Cpp.ReadBase());
  Core.Print(Cpp.ReadElement());
  Core.Print(Cpp.ReadVirtual());
  Core.Print(Cpp.ReadEmpty());
  return 0;
}
