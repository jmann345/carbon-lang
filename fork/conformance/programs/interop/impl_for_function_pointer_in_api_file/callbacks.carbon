// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "callbacks";

import Cpp inline '''
using Callback = void (*)(int);
''';

interface HasId {
  fn Id() -> i32;
}
class Wrap(T: type) {}

impl Wrap(Cpp.Callback) as HasId {
  fn Id() -> i32 { return 4; }
}

fn PrintId();
