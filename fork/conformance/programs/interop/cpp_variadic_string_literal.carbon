// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — importing/calling C++ functions and methods
// KNOWN-FAIL: COMPILE-FAIL calls with a C++ ellipsis are not supported
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   40
//   42
//
// Future variadic support. The Carbon call never reads its untyped tail.
// The C++ control passes a pointer of the exact type requested by va_arg.

import Core library "io";
import Cpp inline '''c++
#include <cstdarg>
#include <string_view>
int Log(int tag, ...) {
  if (tag != 1) return 40 + tag;
  std::va_list args;
  va_start(args, tag);
  const char* s = va_arg(args, const char*);
  va_end(args);
  return s && s[0] == 'h' && s[1] == 'e' && s[2] == 'l' &&
         s[3] == 'l' && s[4] == 'o' && !s[5] ? 42 : -1;
}
inline int Native() {
  const char* p = "hello";
  return Log(1, p);
}
''';

fn Run() -> i32 {
  Core.Print(Cpp.Log(0, "hello"));
  Core.Print(Cpp.Native());
  return 0;
}
