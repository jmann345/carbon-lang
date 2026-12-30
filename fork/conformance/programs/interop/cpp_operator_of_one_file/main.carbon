// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — exporting Carbon operator overloads into C++
// COMPILE-ARGS: --clang-arg=-std=c++20
// KNOWN-FAIL: OUTPUT-MISMATCH a template from a header finds the operator of its file, and the linker keeps one of the two
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   111
//   211
//   112
//   212
//   113
//   213
//   -1
//   -1
//
// Two files have an `impl` for `X` and the same C++ class, which only a C++ class
// allows. Each file uses its own one, in C++ and in Carbon. A template from a
// header that both include has to have one meaning, so it has to use none.

import Core library "io";
import library "x";
import library "first";
import library "second";

fn Run() {
  var x: X = {.v = 10};
  Core.Print(DirectFirst(&x));
  Core.Print(DirectSecond(&x));
  Core.Print(ConvertsFirst(&x));
  Core.Print(ConvertsSecond(&x));
  Core.Print(CarbonFirst(&x));
  Core.Print(CarbonSecond(&x));
  Core.Print(HeaderFirst(&x));
  Core.Print(HeaderSecond(&x));
}
