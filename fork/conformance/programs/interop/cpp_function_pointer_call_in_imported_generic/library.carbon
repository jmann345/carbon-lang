// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "library";

import Core library "io";
import Cpp inline '''c++
using IntFn = int (*)(int);
''';

fn Apply[T: Core.Copy](f: Cpp.IntFn, n: i32, x: T) -> T {
  Core.Print(f(n));
  return x;
}
