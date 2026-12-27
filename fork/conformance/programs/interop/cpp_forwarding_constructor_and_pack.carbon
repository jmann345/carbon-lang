// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — importing/calling C++ functions and methods
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//   2
//   1
//   1
//   1
//
// The constructor has no implicit object argument. All has one, followed
// by the target and a pack of three pointer variables. Each write must
// reach the variable, including the one at file scope.

import Core library "io";
import Cpp inline '''c++
struct Rebinder {
  int calls;
  template <typename T>
  Rebinder(T&& p, int& target) : calls(1) { p = &target; }
  template <typename... Ts>
  int All(int& target, Ts&&... ps) {
    ((ps = &target), ...);
    return ++calls;
  }
};
''';

var file_target: i32 = 5;
var file_pointer: i32* = &file_target;

fn Run() {
  var a: i32 = 1;
  var b: i32 = 2;
  var p: i32* = &a;
  var q: Core.Optional(i32*) = &b;
  var r: Cpp.Rebinder = Cpp.Rebinder.Rebinder(ref p, ref b);
  Core.Print(*p);
  Core.Print(r.All(ref a, ref file_pointer, ref q, ref p));
  Core.Print(*file_pointer);
  Core.Print(*q.Get());
  Core.Print(*p);
}
