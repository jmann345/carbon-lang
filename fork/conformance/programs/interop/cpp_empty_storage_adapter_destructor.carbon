// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   3
//   4
//
// The adapter inherits Tag's stride and has a destructor of its own.
// Count the arrays in Carbon, in automatic C++ storage and on the C++ heap.

import Core library "io";
import Cpp;

var drops: i32 = 0;
class Tag {}
class View {
  adapt Tag;
  impl as Core.DestroyImpl {
    fn Op(unused ref self) { drops += 1; }
  }
}

fn InCarbon() {
  var unused row: array(View, 2) = (({} as Tag) as View, ({} as Tag) as View);
}

inline Cpp '''c++
inline int Layout() {
  return sizeof(Carbon::Tag) > 0 &&
         sizeof(Carbon::View) == sizeof(Carbon::Tag) &&
         alignof(Carbon::View) == alignof(Carbon::Tag);
}
inline void Local() { Carbon::View a[3]; }
inline void Heap(int n) { delete[] new Carbon::View[n]; }
''';

fn Run() {
  Core.Print(Cpp.Layout());
  InCarbon();
  Core.Print(drops);
  drops = 0;
  Cpp.Local();
  Core.Print(drops);
  drops = 0;
  Cpp.Heap(4);
  Core.Print(drops);
}
