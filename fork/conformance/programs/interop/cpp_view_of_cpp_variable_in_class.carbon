// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// KNOWN-FAIL: COMPILE-FAIL C++ code can't name a view of a C++ variable that is a member of a Carbon class
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   7
//
// A Carbon class has a view of a C++ `thread_local` variable, which C++ code
// names in two threads.

import Core library "io";
import Cpp library "<thread>";

inline Cpp '''c++
thread_local int number = 3;
''';

class Views {
  let ref view: const i32 = Cpp.number;
}

inline Cpp '''c++
int Read() { return Carbon::Views::view; }

int ReadInThread() {
  int result = 0;
  std::thread thread([&] {
    number = 7;
    result = Read();
  });
  thread.join();
  return result;
}
''';

fn Run() -> i32 {
  Core.Print(Cpp.Read());
  Core.Print(Cpp.ReadInThread());
  return 0;
}
