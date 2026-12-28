// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — importing/calling C++ functions and methods
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   17
//   1234
//   17
//   23
//   9
//   154
//
// Source, Argument, static Read, destruction and instance Read record
// 1, 2, 3, 4 and 5. The type-qualified call has no receiver lifetime.

import Core library "io";
import Cpp inline '''c++
static int trace;
inline void Stamp(int n) noexcept { trace = trace * 10 + n; }
inline int Trace() noexcept {
  int result = trace;
  trace = 0;
  return result;
}
struct Reader {
  int n;
  ~Reader() noexcept { Stamp(4); }
  static int Read(int x) noexcept { Stamp(3); return x + 10; }
  int Read() const noexcept { Stamp(5); return n; }
};
inline Reader Source() noexcept { Stamp(1); return {9}; }
inline int Argument() noexcept { Stamp(2); return 7; }
''';

fn ViaObject() -> i32 { return Cpp.Source().Read(Cpp.Argument()); }
fn ViaType() -> i32 { return Cpp.Reader.Read(Cpp.Argument()); }
fn Instance() -> i32 { return Cpp.Source().Read(); }

fn Run() -> i32 {
  Core.Print(ViaObject());
  Core.Print(Cpp.Trace());
  Core.Print(ViaType());
  Core.Print(Cpp.Trace());
  Core.Print(Instance());
  Core.Print(Cpp.Trace());
  return 0;
}
