// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Control flow: loops incl. range-based and C/C++ loop equivalents
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   100
//   101
//   102
//   -3
//   1000
//   0
//   1001
//   200
//   201
//   202
//   -4
//   1002
//   7
//   7
//   1003
//
// The range of a `for` is evaluated once, before the loop, and what it makes
// lives until the end of the loop (docs/design/control_flow/loops.md, "Loop
// desugaring"). That includes the argument of a `var` parameter, which the
// caller owns: it is destroyed once, after the last pass, also when there is no
// pass and when the loop has a variable of its own. The vector would be freed
// twice otherwise.

import Core library "io";
import Cpp inline '''c++
#include <vector>
using Vector = std::vector<int>;
inline auto MakeVector(int size) -> Vector { return Vector(size, 7); }
inline auto Size(const Vector& v) -> int { return static_cast<int>(v.size()); }
''';

class Object {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}

fn RangeOf(var object: Object) -> Core.IntRange(32) {
  return Core.Range(object.id);
}
fn Indices(var vector: Cpp.Vector) -> Core.IntRange(32) {
  return Core.Range(Cpp.Size(vector));
}

fn Run() -> i32 {
  for (i: i32 in RangeOf({.id = 3})) { Core.Print(100 + i); }
  Core.Print(1000);
  for (i: i32 in RangeOf({.id = 0})) { Core.Print(100 + i); }
  Core.Print(1001);
  for (var i: i32 in RangeOf({.id = 4})) {
    if (i == 3) { break; }
    Core.Print(200 + i);
  }
  Core.Print(1002);
  for (unused i: i32 in Indices(Cpp.MakeVector(2))) { Core.Print(7); }
  for (unused i: i32 in Indices(Cpp.MakeVector(0))) { Core.Print(8); }
  Core.Print(1003);
  return 0;
}
