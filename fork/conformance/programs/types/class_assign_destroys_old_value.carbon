// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// KNOWN-FAIL: RUN-FAIL an assignment does not destroy the value it overwrites
// EXPECT-EXIT: 1
//
// Assignment destroys the destination and moves the new value into it, so one
// handle is open afterwards (docs/design/assignment.md, "Tuples, structs,
// choice types, and data classes").

import Cpp inline '''c++
inline int open_handles = 0;
struct Handle {
  Handle() { ++open_handles; }
  Handle(const Handle&) { ++open_handles; }
  ~Handle() { --open_handles; }
};
''';

class File { var handle: Cpp.Handle; }

fn Open() -> File { return {.handle = Cpp.Handle.Handle()}; }

fn Run() -> i32 {
  var file: File = Open();
  file = Open();
  return Cpp.open_handles;
}
