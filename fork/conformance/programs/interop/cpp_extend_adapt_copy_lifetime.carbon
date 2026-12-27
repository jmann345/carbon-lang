// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   7
//   0
//
// Copying W calls Res's copy constructor once and preserves n. Both
// objects are destroyed by the time Use returns.

import Core library "io";
import Cpp inline '''c++
inline int copies = 0;
inline int live = 0;
struct Res {
  int n;
  Res(int n) : n(n) { ++live; }
  Res(const Res& o) : n(o.n) { ++copies; ++live; }
  ~Res() { --live; }
};
''';
class W { extend adapt Cpp.Res; }

fn Dup[T: Core.Copy](x: T) -> T { return x.(Core.Copy.Op)(); }

fn Use() {
  var r: W = Cpp.Res.Res(7) as W;
  var y: W = Dup(r);
  Core.Print(Cpp.copies);
  Core.Print((y as Cpp.Res).n);
}

fn Run() {
  Use();
  Core.Print(Cpp.live);
}
