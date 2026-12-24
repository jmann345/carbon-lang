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
//   5
//   6
//   7
//
// C++ classes and enumerations without a name of their own have the first
// typedef name of their declaration. Each has its own `impl` here.

import Core library "io";
import Cpp inline '''c++
typedef struct { int value; } First, AlsoFirst;
typedef struct { int value; } Second;
typedef union { int value; float other; } Union;
typedef enum { Red } Color;
using Alias = struct { int value; };
namespace N { typedef struct { int value; } First; }
struct Outer { typedef struct { int value; } First; };
''';

interface Name { fn Get() -> i32; }

impl Cpp.First as Name { fn Get() -> i32 { return 1; } }
impl Cpp.Second as Name { fn Get() -> i32 { return 2; } }
impl Cpp.Union as Name { fn Get() -> i32 { return 3; } }
impl Cpp.Color as Name { fn Get() -> i32 { return 4; } }
impl Cpp.Alias as Name { fn Get() -> i32 { return 5; } }
impl Cpp.N.First as Name { fn Get() -> i32 { return 6; } }
impl Cpp.Outer.First as Name { fn Get() -> i32 { return 7; } }

fn Run() -> i32 {
  Core.Print(Cpp.AlsoFirst.(Name.Get)());
  Core.Print(Cpp.Second.(Name.Get)());
  Core.Print(Cpp.Union.(Name.Get)());
  Core.Print(Cpp.Color.(Name.Get)());
  Core.Print(Cpp.Alias.(Name.Get)());
  Core.Print(Cpp.N.First.(Name.Get)());
  Core.Print(Cpp.Outer.First.(Name.Get)());
  return 0;
}
