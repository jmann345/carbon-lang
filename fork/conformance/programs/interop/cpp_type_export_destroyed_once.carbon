// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: RUN-FAIL C++ destroys the fields of a Carbon class twice
// EXPECT-EXIT: 1
//
// A C++ local variable of a Carbon class closes the class's C++ handle once:
// the fields of a value are destroyed when the value goes out of scope
// (docs/design/classes.md, "Data members have an order").

import Cpp inline '''c++
inline int closed = 0;
struct Handle { ~Handle() { ++closed; } };
''';

class File { var handle: Cpp.Handle; }

fn Open() -> File { return {.handle = Cpp.Handle.Handle()}; }

inline Cpp '''c++
inline void OpenAndClose() { Carbon::File file = Carbon::Open(); }
''';

fn Run() -> i32 {
  Cpp.OpenAndClose();
  return Cpp.closed;
}
