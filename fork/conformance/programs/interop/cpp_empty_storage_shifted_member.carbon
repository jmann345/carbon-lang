// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   31
//   47
//
// The first byte of Live holds a number. Its Tag is one byte later,
// so the empty base of Frame can share the start of its first member.
// Both Frames are away from the start of the containing object. Their
// base tags and member tags occupy four consecutive addresses.

import Core library "io";
import Cpp;

base class Tag {}
class Live { var n: i8; var tag: Tag; }
union Slot { var other: i16; var live: Live; }
class Frame { extend base: Tag; var slot: Slot; }
class Envelope { var prefix: i32; var rows: array(Frame, 2); }

inline Cpp '''c++
using Addr = __UINTPTR_TYPE__;
using T = Carbon::Tag;
inline int Check(Carbon::Envelope* p, T* base0, T* tag0, T* base1, T* tag1) {
  if (!__is_standard_layout(Carbon::Frame) ||
      __builtin_offsetof(Carbon::Frame, slot) != 0 ||
      sizeof(Carbon::Frame) != 2 || sizeof(*p) != 8) return -1;
  if (base0 != static_cast<T*>(&p->rows[0]) ||
      base1 != static_cast<T*>(&p->rows[1]) ||
      tag0 != &p->rows[0].slot.live.tag ||
      tag1 != &p->rows[1].slot.live.tag) return -2;
  if (Addr(base0) != Addr(p) + 4 || Addr(tag0) != Addr(p) + 5 ||
      Addr(base1) != Addr(p) + 6 || Addr(tag1) != Addr(p) + 7) return -3;
  p->rows[1].slot.live.n = 47;
  return p->rows[0].slot.live.n;
}
''';

fn Run() {
  var x: Envelope = {
    .prefix = 19,
    .rows = (
      {.base = {}, .slot = {.live = {.n = 31, .tag = {}}}},
      {.base = {}, .slot = {.live = {.n = 41, .tag = {}}}})
  };
  Core.Print(Cpp.Check(&x, &x.rows[0].base, &x.rows[0].slot.live.tag,
                       &x.rows[1].base, &x.rows[1].slot.live.tag));
  Core.Print(x.rows[1].slot.live.n as i32);
}
