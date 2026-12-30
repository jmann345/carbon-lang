// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   31
//   -32
//   40
//   -31
//   50
//
// A call that returns a C++ enum by reference runs once and gives the
// caller no object to destroy. A call that returns one by copy initializes
// either a local that owns it or a discarded result that ends here.

import Core library "io";
import Cpp inline '''c++
enum class Tag : int { Held = 31, Fresh = 32, Borrowed = 33 };
inline int reads = 0;
inline auto Held() -> Tag { return Tag::Held; }
inline auto Fresh() noexcept -> Tag { return Tag::Fresh; }
inline auto View() noexcept -> Tag& {
  ++reads;
  static Tag item = Tag::Borrowed;
  return item;
}
inline auto Reads() -> int { return reads; }
''';

impl Cpp.Tag as Core.DestroyImpl {
  fn Op(ref self) { Core.Print(-(self as i32)); }
}

fn Exercise() {
  var held: Cpp.Tag = Cpp.Held();
  held;
  Cpp.Tag.Borrowed;
  Cpp.View();
  Core.Print(Cpp.Reads());
  Core.Print(held as i32);
  Cpp.Fresh();
  Core.Print(40);
}

fn Run() {
  Exercise();
  Core.Print(50);
}
