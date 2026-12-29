// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: Optional
// KNOWN-FAIL: OUTPUT-MISMATCH replacing Some with None skips destruction of the C++ payload
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//   1
//   1
//   0
//
// The source survives both assignments. Only the first replaces a payload.

import Core library "io";
import Cpp inline '''c++
inline int live = 0;
struct Resource {
  int id;
  explicit Resource(int id) : id(id) { ++live; }
  Resource(const Resource& other) : id(other.id) { ++live; }
  ~Resource() { --live; }
};
inline int Live() { return live; }
''';

fn Use() {
  var source: Cpp.Resource = Cpp.Resource.Resource(7);
  var slot: Core.Optional(Cpp.Resource) = Core.Optional(Cpp.Resource).Some(source);
  Core.Print(Cpp.Live());
  slot = Core.Optional(Cpp.Resource).None();
  Core.Print(Cpp.Live());
  slot = Core.Optional(Cpp.Resource).None();
  Core.Print(Cpp.Live());
  if (slot.HasValue()) {
    Core.Print(-1);
  }
}

fn Run() -> i32 {
  Use();
  Core.Print(Cpp.Live());
  return 0;
}
