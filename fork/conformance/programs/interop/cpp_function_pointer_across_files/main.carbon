// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   8
//   123
//   10
//   15
//   1
//   21
//
// The library has C++ function pointer types in the signatures of functions, as
// a field, and in an impl. Each is the same type here.

import Core library "io";
import library "library";
import Cpp library "callbacks.h";

fn CarbonTimesThree(n: i32) -> i32 { return 3 * n; }

fn Run() {
  Core.Print(Apply(Cpp.GetTwice(), 4));
  Core.Print(ApplyToPoint(Cpp.GetSum(), Cpp.MakePoint(3)));

  var handler: Handler = {.f = Cpp.GetTwice()};
  Core.Print(handler.Handle(5));
  handler.f = CarbonTimesThree;
  Core.Print(handler.f(5));

  Core.Print(Cpp.IntFn.(Named.Name)());
  let swap: Cpp.FnFn = MakeSwap();
  Core.Print(swap(Cpp.GetTwice())(7));
}
