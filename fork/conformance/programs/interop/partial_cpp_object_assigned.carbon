// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: RUN-FAIL an assignment does not destroy the C++ value it overwrites
// EXPECT-EXIT: 1
//
// Assignment to an object of type `partial Cpp.Handle` ends the old value, as
// it does for an object of type `Cpp.Handle`, so one handle is open afterwards
// (docs/design/assignment.md, "Tuples, structs, choice types, and data
// classes").

import Cpp inline '''c++
inline int open_handles = 0;
struct Handle {
  Handle() { ++open_handles; }
  Handle(const Handle&) { ++open_handles; }
  ~Handle() { --open_handles; }
};
''';

fn Open() -> partial Cpp.Handle { return Cpp.Handle.Handle(); }

fn Run() -> i32 {
  var handle: partial Cpp.Handle = Open();
  handle = Open();
  return Cpp.open_handles;
}
