// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "shape";

import Cpp inline '''c++
struct Shape { int sides; };
''';

interface Name { fn Get() -> i32; }
match_first {
  impl forall [T: Core.Destroy] T as Name { fn Get() -> i32 { return 2; } }
  impl forall [T: type] T as Name { fn Get() -> i32 { return 1; } }
}

fn AskInLibrary() -> i32 { return Cpp.Shape.(Name.Get)(); }
