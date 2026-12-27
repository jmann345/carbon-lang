// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "b";

import Cpp inline '''c++
using Op = int (*)(int);
extern "C" int Apply(Op op) noexcept;
''';

private fn Step(n: i32) -> i32 { return n + 100; }

fn InvokeB[T: type](unused x: T) -> i32 { return Cpp.Apply(Step); }
