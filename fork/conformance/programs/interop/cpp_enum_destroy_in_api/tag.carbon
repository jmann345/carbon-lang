// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "tag";

import Core library "io";
import Cpp inline '''c++
enum class Tag : int { Value = 7 };
''';

impl Cpp.Tag as Core.DestroyImpl {
  fn Op(ref self) { Core.Print(self as i32); }
}

fn UseTag();
