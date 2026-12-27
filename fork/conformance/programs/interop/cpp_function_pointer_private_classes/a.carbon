// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "a";
import Cpp;

class Pair { var a: i32; var b: i32; }

fn Make() -> Pair { return {.a = 1, .b = 7}; }

private class Worker {
  fn Flip(p: Pair) -> Pair { return {.a = p.b, .b = p.a}; }
}

inline Cpp '''c++
extern "C" int Apply(Carbon::Pair (*op)(Carbon::Pair)) noexcept;
''';

fn InvokeA[T: type](unused x: T) -> i32 { return Cpp.Apply(Worker.Flip); }
