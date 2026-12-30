// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   8
//   1
//   14
//   2
//
// An ordinary field takes space even when its type is empty. The parameter
// owns that field, so each call destroys one Tag. The integer checks both
// directions of the transfer.

import Core library "io";
import Cpp;

var drops: i32 = 0;

class Tag {
  impl as Core.DestroyImpl {
    fn Op(unused ref self) { drops += 1; }
  }
}
class Packet { var tag: Tag; var value: i32; }

fn Make(n: i32) -> Packet { return {.tag = {}, .value = n}; }

inline Cpp '''c++
[[gnu::noinline]] int Take(Carbon::Packet p) {
  if (!__is_empty(Carbon::Tag) || !__is_standard_layout(Carbon::Packet) ||
      __builtin_offsetof(Carbon::Packet, value) == 0) return -1;
  return p.value + 1;
}
inline int Call() { return Take(Carbon::Make(13)); }
''';

fn Run() {
  Core.Print(Cpp.Take(Make(7)));
  Core.Print(drops);
  Core.Print(Cpp.Call());
  Core.Print(drops);
}
