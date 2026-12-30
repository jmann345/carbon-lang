// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   24
//
// The sample of docs/design/interoperability/README.md, "Tuple and struct patterns
// as parameters" (fork/designdocs/check_samples.py).

import Core library "io";
import Cpp;

fn Area((width: i32, height: i32), {.scale = scale: i32}) -> i32 {
  return width * height * scale;
}

inline Cpp '''c++
inline int UseArea() { return Carbon::Area(3, 4, 2); }
''';

fn Run() -> i32 {
  Core.Print(Cpp.UseArea());
  return 0;
}
