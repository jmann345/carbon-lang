// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "name";

import Cpp inline '''c++
struct { int a; } va;
struct { int b; } vb;
using A = decltype(va);
using B = decltype(vb);
''';

class Box(T: type) {}

interface Name { fn Get() -> i32; }
impl Box(Cpp.A) as Name { fn Get() -> i32 { return 1; } }
impl Box(Cpp.B) as Name { fn Get() -> i32 { return 2; } }
