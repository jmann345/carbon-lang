// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   37
//   37
//   53
//   2
//
// Header adds a vtable pointer to a class with an empty base. The two
// languages must locate it after the pointer, recover the enclosing
// object, and agree how far apart two Headers are. Make each virtual
// call in the language that installed the vtable.

import Core library "io";
import Cpp;

var copies: i32 = 0;

base class Tag {
  impl as Core.Copy {
    fn Op(unused self) -> Self { copies += 1; return {}; }
  }
}
base class Header {
  extend base: Tag;
  virtual fn Read(unused self) -> i32 { return 31; }
}
class Record {
  extend base: Header;
  var n: i32;
  override fn Read(self) -> i32 { return self.n; }
}

fn GetTag(p: Header*) -> Tag* { return &p->base; }
fn Replace(dst: Tag*, src: Tag*) { *dst = *src; }
fn Dispatch(p: Header*) -> i32 { return p->Read(); }

inline Cpp '''c++
using Addr = __UINTPTR_TYPE__;

inline int Rows(Carbon::Header* a, Carbon::Header* b) {
  auto* root = Carbon::GetTag(a);
  return root == static_cast<Carbon::Tag*>(a) &&
         Addr(root) - Addr(a) >= sizeof(void*) &&
         Addr(root) - Addr(a) < sizeof(*a) &&
         static_cast<Carbon::Header*>(root) == a &&
         Addr(b) - Addr(a) == sizeof(*a);
}

inline int FromCarbon(Carbon::Record* p, Carbon::Tag* root, int* n) {
  Carbon::Tag* base = p;
  if (base != root || &p->n != n) return -1;
  if (Addr(n) - Addr(p) < sizeof(Carbon::Header)) return -2;
  Carbon::Tag src;
  Carbon::Replace(base, &src);
  return p->n;
}

struct Leaf : Carbon::Header {
  int n = 53;
  int Read() const override { return n; }
};

[[gnu::noinline]] inline int ReadLeaf(Carbon::Header* p) { return p->Read(); }

inline int FromCpp() {
  Leaf leaf;
  Carbon::Header* p = &leaf;
  auto* root = Carbon::GetTag(p);
  if (root != static_cast<Carbon::Tag*>(p)) return -1;
  if (static_cast<Carbon::Header*>(root) != p) return -2;
  if (Addr(&leaf.n) - Addr(p) < sizeof(*p)) return -3;
  Carbon::Tag src;
  Carbon::Replace(root, &src);
  return ReadLeaf(p);
}
''';

fn Run() {
  var rows: array(Header, 2) = ({.base = {}}, {.base = {}});
  Core.Print(Cpp.Rows(&rows[0], &rows[1]));
  var x: Record = {.base = {.base = {}}, .n = 37};
  Core.Print(Cpp.FromCarbon(&x, &x.base.base, &x.n));
  Core.Print(Dispatch(&x));
  Core.Print(Cpp.FromCpp());
  Core.Print(copies);
}
