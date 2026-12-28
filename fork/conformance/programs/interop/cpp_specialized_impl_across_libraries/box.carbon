// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "box";

import Cpp inline '''c++
struct Plain { ~Plain() noexcept(false) {} };
''';

class Box(T: Core.Destroy) {}

interface Kind { fn Get() -> i32; }
impl forall [T: Core.Destroy] Box(T) as Kind { fn Get() -> i32 { return 1; } }
impl Box(Cpp.Plain) as Kind { fn Get() -> i32 { return 2; } }

fn KindInLibrary() -> i32 { return Box(Cpp.Plain).(Kind.Get)(); }
