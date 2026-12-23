// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "shape";

import Cpp inline '''c++
struct Shape { int sides; };
inline Shape* _Nonnull NewShape() { static Shape s{3}; return &s; }
''';

interface Name { fn Get() -> i32; }
match_first {
  impl forall [T: Core.Destroy] T as Name { fn Get() -> i32 { return 2; } }
  impl forall [T: type] T as Name { fn Get() -> i32 { return 1; } }
}

fn Ask[T: type](unused p: T*) -> i32 { return T.(Name.Get)(); }

fn GetShape() -> Cpp.Shape* { return Cpp.NewShape(); }
fn AskInLibrary() -> i32 { return Ask(Cpp.NewShape()); }
