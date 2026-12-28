// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "mark";

import Cpp inline '''c++
#ifndef LOG_H_
#define LOG_H_
struct Log { int lines = 0; };
inline short Next(Log& log) { return ++log.lines; }
#endif
''';

fn Mark[T: type](unused x: T, ref log: Cpp.Log) -> i16 {
  return Cpp.Next(ref log);
}
