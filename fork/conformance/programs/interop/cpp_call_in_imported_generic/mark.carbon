// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "mark";

import Cpp inline '''c++
struct Log { int lines = 0; };
inline short Next(Log& log) { return ++log.lines; }
''';

fn Mark[T: type](unused x: T, ref log: Cpp.Log) -> i16 {
  return Cpp.Next(ref log);
}
