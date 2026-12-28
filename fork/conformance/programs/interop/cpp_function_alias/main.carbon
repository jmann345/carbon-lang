// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//   2
//   101
//   101
//   2
//
// A C++ function that is an alias of another one is called by its own name, as
// C++ calls it: `replacement.carbon` defines the symbol `Weak`, which replaces
// the weak alias but not the function that it stands for. The functions are
// `noexcept`, so Carbon calls them directly.

import Core library "io";
import Cpp inline '''c++
extern "C" int Implementation(int n) noexcept { return n + 1; }
extern "C" int Strong(int n) noexcept
    __attribute__((alias("Implementation")));
extern "C" int Weak(int n) noexcept
    __attribute__((weak, alias("Implementation")));
inline int CallWeak(int n) noexcept { return Weak(n); }

typedef int Function(int);
extern "C" Function* Choose() { return Implementation; }
extern "C" int Chosen(int n) noexcept __attribute__((ifunc("Choose")));
''';

fn Run() {
  Core.Print(Cpp.Implementation(1));
  Core.Print(Cpp.Strong(1));
  Core.Print(Cpp.Weak(1));
  Core.Print(Cpp.CallWeak(1));
  Core.Print(Cpp.Chosen(1));
}
