// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   10
//   7
//   3
//
// A field of a struct type that is named `.base` is an ordinary field: it holds
// a complete object, and only the `.base` of a class is a base class subobject.
// So a virtual call through the field finds the vtable of the field's class, and
// the field can have a type that is not a class.

import Core library "io";

base class Counter {
  var n: i32;
  virtual fn Get(self) -> i32 { return self.n; }
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(self.n); } }
}

fn Get(counter: Counter*) -> i32 { return counter->Get(); }

fn Run() {
  var a: {.base: Counter, .x: i32} = {.base = {.n = 3}, .x = 4};
  Core.Print(Get(&a.base));
  var b: {.base: i32, .x: i32} = {.base = 4, .x = 6};
  Core.Print(b.base + b.x);
  var unused c: {.base: Counter} = {.base = {.n = 7}};
}
