// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "a";
import Cpp;

private class Worker {
  musteval fn Step() -> i32 { return 1; }
}

inline Cpp '''c++
extern "C" int Apply(int (*op)()) noexcept;
''';

fn InvokeA[T: type](unused x: T) -> i32 { return Cpp.Apply(Worker.Step); }
