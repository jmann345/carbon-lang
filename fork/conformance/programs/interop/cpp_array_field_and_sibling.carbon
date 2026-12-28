// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: OUTPUT-MISMATCH C++ destroys a sibling but omits the operation declared for the array field of a generic owner
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   12
//   0
//   7
//   12
//
// A generic class holds an ordinary array with its own destructor. C++
// should destroy that field in the same way that Carbon does.

import Core library "io";
import Cpp;

class Item { var n: i32; }
impl array(Item, 2) as Core.DestroyImpl {
  fn Op(ref self) { Core.Print(10 * self[0].n + self[1].n); }
}

class Peer {
  var n: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(self.n); } }
}
class Owner(T: type) {
  var a: array(Item, 2);
  var extra: Peer;
}
fn Make() -> Owner(i32) { return {.a = ({.n = 1}, {.n = 2}), .extra = {.n = 7}}; }
fn InCarbon() { var unused x: Owner(i32) = Make(); }

inline Cpp '''c++
inline void Use() { auto x = Carbon::Make(); }
''';

fn Run() {
  InCarbon();
  Core.Print(0);
  Cpp.Use();
}
