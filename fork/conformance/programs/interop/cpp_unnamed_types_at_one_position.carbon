// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// COMPILE-ARGS: --optimize=none
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   3
//   4
//
// Types without a name at one position are still different types. Here is the text of
// two headers with one file name, and of one file that is included twice.

import Core library "io";
import Cpp inline '''c++
#line 1 "a/types.h"
struct { int x; } a;
#line 1 "b/types.h"
struct { int x; } b;
#define NAME first
#line 1 "kind.inc"
enum { NAME };
#undef NAME
#define NAME second
#line 1 "kind.inc"
enum { NAME };
#undef NAME
using A = decltype(a);
using B = decltype(b);
using First = decltype(first);
using Second = decltype(second);
''';

class Wrap(T: type) {}

interface Name { fn Get(generic T: type) -> i32; }
impl Wrap(Cpp.A) as Name { fn Get(generic T: type) -> i32 { return 1; } }
impl Wrap(Cpp.B) as Name { fn Get(generic T: type) -> i32 { return 2; } }
impl Wrap(Cpp.First) as Name { fn Get(generic T: type) -> i32 { return 3; } }
impl Wrap(Cpp.Second) as Name { fn Get(generic T: type) -> i32 { return 4; } }

fn Run() -> i32 {
  Core.Print(Wrap(Cpp.A).(Name.Get)(bool));
  Core.Print(Wrap(Cpp.B).(Name.Get)(bool));
  Core.Print(Wrap(Cpp.First).(Name.Get)(bool));
  Core.Print(Wrap(Cpp.Second).(Name.Get)(bool));
  return 0;
}
