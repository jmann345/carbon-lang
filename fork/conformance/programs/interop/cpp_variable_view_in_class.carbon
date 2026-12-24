// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   3
//   9
//   4
//   4
//   6
//   7
//
// Views that are members of a class, of a variable of the same class and of one at
// file scope.

import Core library "io";
import Cpp;

class Length {
  var meters: i32;
}

class Printable {
  adapt Length;
  fn Get(self) -> i32 { return (self as Length).meters; }
}

var num: i32 = 6;

class Counter {
  static var total: i32 = 3;
  let ref read_only: const i32 = total;

  static var length: Length = {.meters = 4};
  let ref printable: Printable = length as Printable;

  let ref read_only_num: const i32 = num;
}

inline Cpp '''c++
int ReadTotal() { return Carbon::Counter::total; }
int ReadView() { return Carbon::Counter::read_only; }

// The view of the class comes first here.
int CallView() { return Carbon::Counter::printable.Get(); }
int ReadLength() { return Carbon::Counter::length.meters; }

int ReadNum() { return Carbon::Counter::read_only_num; }
''';

fn Run() -> i32 {
  Core.Print(Cpp.ReadTotal());
  Core.Print(Cpp.ReadView());
  Counter.total = 9;
  Core.Print(Cpp.ReadView());
  Core.Print(Cpp.CallView());
  Core.Print(Cpp.ReadLength());
  Core.Print(Cpp.ReadNum());
  num = 7;
  Core.Print(Cpp.ReadNum());
  return 0;
}
