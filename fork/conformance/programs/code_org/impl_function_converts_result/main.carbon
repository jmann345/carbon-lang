// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Libraries
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   1
//   1
//   2
//   2
//   3
//   3
//   5
//
// The impls of another library have functions with another return type than the
// interface declares. A call here has the type that the interface declares, if it
// names the class and in a checked generic.

import Core library "io";
import library "numbers";

fn Get[T: GetLong](t: T) -> i32 { return t.(GetLong.Get)() as i32; }

fn Run() -> i32 {
  let number: Number = {.n = 1};
  Core.Print(number.(GetLong.Get)() as i32);
  Core.Print(Get(number));
  var converted: i64 = number;
  Core.Print(converted as i32);
  let inner: Outer.Inner = {.n = 2};
  Core.Print(inner.(GetLong.Get)() as i32);
  Core.Print(Get(inner));
  let wrapped: Wrapped(bool) = {.n = 3};
  Core.Print(wrapped.(GetLong.Get)() as i32);
  Core.Print(Get(wrapped));
  var original: Copied = {.n = 4};
  var copy: Copied = original;
  Core.Print(copy.n);
  return 0;
}
