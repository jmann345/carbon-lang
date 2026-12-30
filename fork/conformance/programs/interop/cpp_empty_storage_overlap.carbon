// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// COMPILE-ARGS: --clang-arg=-std=c++20
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   37
//   53
//   2
//
// A standard-layout Tagged shares its start with both the base and value.
// C++ can also place a member over value. Each assignment through a Tag
// pointer invokes Copy but leaves the integer at its destination intact.

import Core library "io";
import Cpp;

var copies: i32 = 0;

base class Tag {
  impl as Core.Copy {
    fn Op(unused self) -> Self { copies += 1; return {}; }
  }
}
class Tagged { extend base: Tag; var value: i32; }

fn Replace(dst: Tag*, src: Tag*) { *dst = *src; }
fn Read(p: Tagged*) -> i32 { return p->value; }

inline Cpp '''c++
struct Member {
  [[no_unique_address]] Carbon::Tag tag;
  int value;
};
inline int Base() {
  Carbon::Tagged obj;
  Carbon::Tag source;
  obj.value = 37;
  Carbon::Tag* root = &obj;
  if (!__is_standard_layout(Carbon::Tagged) ||
      __builtin_offsetof(Carbon::Tagged, value) != 0 ||
      static_cast<void*>(root) != &obj.value ||
      static_cast<void*>(root) != &obj) return -1;
  Carbon::Replace(root, &source);
  return Carbon::Read(&obj);
}
inline int Field() {
  Member obj;
  Carbon::Tag source;
  obj.value = 53;
  if (static_cast<void*>(&obj.tag) != &obj.value) return -1;
  Carbon::Replace(&obj.tag, &source);
  return obj.value;
}
''';

fn Run() {
  Core.Print(Cpp.Base());
  Core.Print(Cpp.Field());
  Core.Print(copies);
}
