// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — importing/calling C++ functions and methods
// EXPECT-STDOUT:
//   1
//   1
//   0
//   10
//   11
//   12
//   0
//   30
//
// A condition converts a C++ object to `bool`, and an index converts one to an
// integer, also if its conversion function returns another type.

import Core library "io";
import Cpp inline '''c++
struct Count {
  int value;
  explicit Count(int value) : value(value) {}
  operator int() const { return value; }
};
struct Part {
  double value;
  explicit Part(double value) : value(value) {}
  operator double() const { return value; }
};
struct IntPtr {
  int* p = nullptr;
  operator int*() const { return p; }
};
struct Position {
  operator long() const { return 2; }
};
''';

fn Run() -> i32 {
  let many: Cpp.Count = Cpp.Count.Count(256);
  let none: Cpp.Count = Cpp.Count.Count(0);
  let half: Cpp.Part = Cpp.Part.Part(0.5);
  let null: Cpp.IntPtr = Cpp.IntPtr.IntPtr();

  Core.Print(if many then 1 else 0);
  Core.Print(if half then 1 else 0);
  Core.Print(if null then 1 else 0);
  if (not none) { Core.Print(10); }
  if (many and half) { Core.Print(11); }
  if (null or many) { Core.Print(12); }

  var n: i32 = 3;
  while (Cpp.Count.Count(n)) { n -= 1; }
  Core.Print(n);

  var numbers: array(i32, 3) = (10, 20, 30);
  Core.Print(numbers[Cpp.Position.Position()]);
  return 0;
}
