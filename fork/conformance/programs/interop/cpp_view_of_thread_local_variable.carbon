// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   7771
//   3331
//
// Views of a C++ `thread_local` variable. In each thread, C++ code that names a
// view gets the variable of that thread, as Carbon code does.

import Core library "io";
import Cpp library "<thread>";

inline Cpp '''c++
thread_local int number = 3;
''';

let ref view: const i32 = Cpp.number;
let ref same: i32 = Cpp.number;

fn ReadInCarbon() -> i32 { return view; }

inline Cpp '''c++
int start = Carbon::view;

int ReadAll() {
  return Carbon::ReadInCarbon() * 1000 + Carbon::same * 100 +
         Carbon::view * 10 + (&Carbon::view == &number);
}

int ReadAllInThread() {
  int result = 0;
  std::thread thread([&] {
    number = 7;
    result = ReadAll();
  });
  thread.join();
  return result;
}
''';

fn Run() -> i32 {
  Core.Print(Cpp.start);
  Core.Print(Cpp.ReadAllInThread());
  Core.Print(Cpp.ReadAll());
  return 0;
}
