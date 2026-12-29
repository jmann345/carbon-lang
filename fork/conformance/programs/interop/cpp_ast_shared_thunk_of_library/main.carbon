// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// COMPILE-ARGS: --share-cpp-ast --optimize=speed
// KNOWN-FAIL: LINK-FAIL with one C++ AST, only the file that exports a Carbon function has the thunk that C++ calls, also if another file emits the C++ code
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
//   7
//
// The C++ functions of the library are inline, so this file emits them. They
// call Carbon functions of the library. It works with `--optimize=none`.

import Core library "io";
import Cpp;
import library "lib";

fn Run() {
  Core.Print(Cpp.CallAddOne(4));
  Core.Print(Cpp.CallGet(7));
}
