// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "b";
import library "a";
import Cpp;

private class Worker {
  fn Flip(p: Pair) -> Pair { return {.a = p.b + 1, .b = p.a}; }
}

inline Cpp '''c++
extern "C" int Apply(Carbon::Pair (*op)(Carbon::Pair)) noexcept;
''';

fn InvokeB[T: type](unused x: T) -> i32 { return Cpp.Apply(Worker.Flip); }
