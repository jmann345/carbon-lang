// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "shape";

import Cpp inline '''c++
struct Base { int b; };
struct Shape : Base { int sides; };
inline Shape* _Nonnull NewShape() { static Shape s; return &s; }
''';

overload fn Ask(unused p: Cpp.Base*) -> i32 { return 2; }
overload fn Ask[T: type](unused p: T*) -> i32 { return 1; }

fn GetShape() -> Cpp.Shape* { return Cpp.NewShape(); }
fn AskInLibrary() -> i32 { return Ask(Cpp.NewShape()); }
