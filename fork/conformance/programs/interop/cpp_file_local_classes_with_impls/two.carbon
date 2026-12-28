// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "two";

import Cpp inline '''c++
namespace { struct Local { int y; }; }
''';
import library "name";

impl Cpp.Local as Name { fn Get() -> i32 { return 2; } }

fn Two() -> i32 { return Cpp.Local.(Name.Get)(); }
