// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "wrapper";

import library "counter";

class Wrapper(N: i32) {
  extend adapt Counter(N);
}
