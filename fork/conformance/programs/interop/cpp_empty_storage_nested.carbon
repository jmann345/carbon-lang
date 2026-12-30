// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   1
//
// The base and each Tag in the first field are distinct objects. C++ and
// Carbon must locate the same subobjects even inside a box or an array.

import Core library "io";
import Cpp;

base class Tag {}
class Box { var tag: Tag; }
class Nested { extend base: Tag; var box: Box; }
class Row { extend base: Tag; var items: array(Tag, 2); }

inline Cpp '''c++
using T = Carbon::Tag;
inline int BoxAddresses(const Carbon::Nested* p, const T* root, const T* tag) {
  return root == static_cast<const T*>(p) && tag == &p->box.tag &&
         root != tag;
}
inline int RowAddresses(const Carbon::Row* p, const T* root, const T* a,
                        const T* b) {
  return root == static_cast<const T*>(p) && a == &p->items[0] &&
         b == &p->items[1] && root != a && root != b && a != b;
}
''';

fn Run() {
  var x: Nested = {.base = {}, .box = {.tag = {}}};
  let x_root: Tag* = &x;
  Core.Print(Cpp.BoxAddresses(&x, x_root, &x.box.tag));
  var y: Row = {.base = {}, .items = ({}, {})};
  let y_root: Tag* = &y;
  Core.Print(Cpp.RowAddresses(&y, y_root, &y.items[0], &y.items[1]));
}
