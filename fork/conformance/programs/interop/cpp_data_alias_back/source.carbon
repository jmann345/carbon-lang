// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "source";

import Cpp inline '''c++
int shared_count = 11;
''';

alias Shared = Cpp.shared_count;
fn ReadInSource() -> i32 { return Cpp.shared_count; }
