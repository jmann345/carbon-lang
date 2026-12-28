// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "name";

import Cpp inline '''c++
struct Point { int y; };
''';

interface Name { fn Get() -> i32; }

impl Cpp.Point as Name { fn Get() -> i32 { return 1; } }

fn GetOfPoint() -> i32 { return Cpp.Point.(Name.Get)(); }
