// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   -7
//   -8
//
// The C++ code of two libraries sees the same class for an adapter of `Box(i32)`,
// so one can pass it by value to the other. Here, only one of them sees the
// impls for `Box(File)`, which have nothing to do with it.

import Core library "io";
import Cpp;
import library "adapter";

class File { var fd: i32; }

impl Box(File) as Core.DestroyImpl {
  fn Op(ref self) { Core.Print(self.value.fd); }
}
impl Box(File) as Core.Copy {
  fn Op(self) -> Self { return {.value = {.fd = self.value.fd + 1}}; }
}

inline Cpp '''c++
int TakeAdapter(Carbon::Adapter adapter);
Carbon::Adapter ReturnAdapter(int n);
inline int Pass(int n) { return TakeAdapter(Carbon::Make(n)); }
inline int Receive(int n) {
  Carbon::Adapter adapter = ReturnAdapter(n);
  return Carbon::Get(&adapter);
}
''';

fn Run() -> i32 {
  Core.Print(Cpp.Pass(-7));
  Core.Print(Cpp.Receive(-8));
  return 0;
}
