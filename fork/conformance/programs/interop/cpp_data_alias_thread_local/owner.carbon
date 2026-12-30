// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "owner";

import Cpp inline '''c++
inline thread_local int item = 37;
''';

alias Shared = Cpp.item;
fn ReadInOwner() -> i32 { return Cpp.item; }
