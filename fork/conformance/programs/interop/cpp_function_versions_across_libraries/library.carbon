// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "library";

import Cpp inline '''c++
__attribute__((target_clones("avx2", "default"))) int Add40(int n) noexcept {
  return n + 40;
}
''';

fn Call[T: type](unused t: T) -> i32 { return Cpp.Add40(1); }
